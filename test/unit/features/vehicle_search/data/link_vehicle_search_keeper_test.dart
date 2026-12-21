import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/features/vehicle_search/data/services/link_vehicle_search_keeper.dart';
import 'package:saddle/features/vehicle_search/domain/entities/vehicle_search_status.dart';
import 'package:saddle/features/vehicle_search/domain/enums/vehicle_search_phase.dart';
import 'package:saddle/features/vehicle_search/domain/enums/vehicle_search_signal.dart';

import '../helpers.dart';

void main() {
  late SearchLink link;
  late SearchGarage garage;
  late SearchRepository repository;

  setUp(() {
    link = SearchLink();
    garage = SearchGarage(addresses: ['AA', 'BB'], selected: 'AA');
    repository = SearchRepository();
  });

  LinkVehicleSearchKeeper build() => LinkVehicleSearchKeeper(
    link: link,
    garage: garage,
    repository: repository,
  );

  test('connects the paired vehicle when search is on', () {
    fakeAsync((async) {
      final keeper = build()..start();
      async.flushMicrotasks();

      expect(link.connects.map((v) => v.address), ['AA']);
      expect(keeper.current.phase, VehicleSearchPhase.searching);
      expect(keeper.current.persistent, isTrue);

      link.setStatus(VehicleLinkStatus.connected);
      expect(keeper.current.phase, VehicleSearchPhase.connected);
    });
  });

  test('does not connect when search is off', () {
    fakeAsync((async) {
      repository.enabled = false;
      final keeper = build()..start();
      async.flushMicrotasks();

      expect(link.connects, isEmpty);
      expect(keeper.current.phase, VehicleSearchPhase.off);
    });
  });

  test('stays idle without a selected vehicle', () {
    fakeAsync((async) {
      garage = SearchGarage();
      final keeper = build()..start();
      async.flushMicrotasks();

      expect(link.connects, isEmpty);
      expect(keeper.current.phase, VehicleSearchPhase.idle);
    });
  });

  test('connects as soon as the rider turns search on', () {
    fakeAsync((async) {
      repository.enabled = false;
      final keeper = build()..start();
      async.flushMicrotasks();

      repository.setEnabledExternally(true);
      async.flushMicrotasks();

      expect(link.connects, hasLength(1));
      expect(keeper.current.phase, VehicleSearchPhase.searching);
    });
  });

  test('retries after the adapter refuses to connect', () {
    fakeAsync((async) {
      link.connectError = const BluetoothException(
        reason: BluetoothFailureReason.poweredOff,
      );
      final keeper = build()..start();
      async.flushMicrotasks();
      expect(link.connects, hasLength(1));
      expect(keeper.current.phase, VehicleSearchPhase.searching);

      async.elapse(const Duration(seconds: 29));
      expect(link.connects, hasLength(1));

      link.connectError = null;
      async.elapse(const Duration(seconds: 1));
      expect(link.connects, hasLength(2));
      expect(link.linkStatus, VehicleLinkStatus.connecting);
    });
  });

  test('pauses after a deliberate disconnect and resumes on reconnect', () {
    fakeAsync((async) {
      final keeper = build()..start();
      async.flushMicrotasks();
      link
        ..setStatus(VehicleLinkStatus.connected)
        ..setStatus(VehicleLinkStatus.disconnected);
      async.elapse(const Duration(minutes: 5));

      expect(link.connects, hasLength(1));
      expect(keeper.current.phase, VehicleSearchPhase.paused);

      link.setStatus(VehicleLinkStatus.connecting);
      expect(keeper.current.phase, VehicleSearchPhase.searching);
    });
  });

  test('switches to a newly selected bike', () {
    fakeAsync((async) {
      final keeper = build()..start();
      async.flushMicrotasks();

      garage.selectBike('BB');
      async.flushMicrotasks();

      expect(link.connects.map((v) => v.address), ['AA', 'BB']);
      expect(keeper.current.vehicle?.address, 'BB');
    });
  });

  test('dials straight away when the vehicle is seen nearby', () {
    fakeAsync((async) {
      build().start();
      async.flushMicrotasks();

      repository.signal(VehicleSearchSignal.nearby);
      async.flushMicrotasks();

      expect(link.redials, 1);
    });
  });

  test('ignores nearby hits while search is off', () {
    fakeAsync((async) {
      repository.enabled = false;
      build().start();
      async.flushMicrotasks();

      repository.signal(VehicleSearchSignal.nearby);
      async.flushMicrotasks();

      expect(link.redials, 0);
    });
  });

  test('turns search off and disconnects on "Stop searching"', () {
    fakeAsync((async) {
      final keeper = build()..start();
      async.flushMicrotasks();
      link.setStatus(VehicleLinkStatus.connected);

      repository.signal(VehicleSearchSignal.stopRequested);
      async.flushMicrotasks();

      expect(repository.enabled, isFalse);
      expect(link.disconnects, 1);
      expect(keeper.current.phase, VehicleSearchPhase.off);
      expect(keeper.current.persistent, isFalse);
    });
  });

  test('applies a stop request made while Dart was not running', () {
    fakeAsync((async) {
      repository.stopRequested = true;
      final keeper = build()..start();
      async.flushMicrotasks();

      expect(repository.stopRequestsTaken, 1);
      expect(repository.enabled, isFalse);
      expect(keeper.current.phase, VehicleSearchPhase.off);
    });
  });

  test('stays off for this run when the stop cannot be saved', () {
    fakeAsync((async) {
      repository.saveFailure = const Failure.unknown();
      final keeper = build()..start();
      async.flushMicrotasks();

      repository.signal(VehicleSearchSignal.stopRequested);
      async.flushMicrotasks();

      expect(keeper.current.phase, VehicleSearchPhase.off);
      expect(link.disconnects, 1);
    });
  });

  test('publishes nothing until the setting is known', () {
    fakeAsync((async) {
      final keeper = build();
      final seen = <VehicleSearchStatus>[];
      keeper
        ..watch().listen(seen.add)
        ..start();

      expect(seen, isEmpty);

      async.flushMicrotasks();
      expect(seen.first.phase, VehicleSearchPhase.searching);
    });
  });

  test('publishes a status only when it changes', () {
    fakeAsync((async) {
      final keeper = build()..start();
      async.flushMicrotasks();
      final seen = <VehicleSearchStatus>[];
      keeper.watch().listen(seen.add);
      async.flushMicrotasks();
      link
        ..setStatus(VehicleLinkStatus.connected)
        ..setStatus(VehicleLinkStatus.connected);
      async.flushMicrotasks();

      expect(seen.map((status) => status.phase), [
        VehicleSearchPhase.searching,
        VehicleSearchPhase.connected,
      ]);
    });
  });

  test('stops reacting after stop()', () {
    fakeAsync((async) {
      final keeper = build()..start();
      async.flushMicrotasks();
      unawaited(keeper.stop());
      async.flushMicrotasks();

      repository.signal(VehicleSearchSignal.nearby);
      garage.selectBike('BB');
      async.flushMicrotasks();

      expect(link.redials, 0);
      expect(link.connects, hasLength(1));
    });
  });
}
