import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/services/vehicle/data/helpers/text_frames.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage_bike.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/features/care/data/data_sources/local/care_local_data_source.dart';
import 'package:saddle/features/care/data/data_sources/local/preferences_care_settings_data_source.dart';
import 'package:saddle/features/care/data/services/care_fuel_anchor_sync.dart';
import 'package:saddle/features/care/data/services/vehicle_care_monitor.dart';
import 'package:saddle/features/care/domain/entities/bike_reading.dart';
import 'package:saddle/features/care/domain/entities/care_alert.dart';
import 'package:saddle/features/care/domain/entities/care_record.dart';
import 'package:saddle/features/care/domain/entities/care_settings.dart';
import 'package:saddle/features/care/domain/entities/fill.dart';
import 'package:saddle/features/care/domain/enums/care_item.dart';
import 'package:saddle/features/care/domain/params/add_fill_params.dart';

import '../../../../../helpers/in_memory_preferences_store.dart';
import '../../helpers/fake_garage_store.dart';
import '../../helpers/fake_navigation_activity.dart';
import '../../helpers/fake_vehicle_link.dart';

class MockLocal extends Mock implements ICareLocalDataSource {}

class _Harness {
  _Harness(this.async) {
    final clock = async.getClock(DateTime(2026, 11, 6, 9));
    monitor = VehicleCareMonitor(
      link: link,
      local: local,
      settings: settings,
      garage: garage,
      navigation: navigation,
      anchors: CareFuelAnchorSync(local: local, garage: garage, link: link),
      clock: clock.now,
    );
    monitor.alerts.listen(alerts.add);
    monitor.start();
  }

  final FakeAsync async;
  final link = FakeVehicleLink();
  final local = MockLocal();
  final garage = FakeGarageStore(selected: 'A');
  final navigation = FakeNavigationActivity();
  final prefs = InMemoryPreferencesStore();
  late final settings = PreferencesCareSettingsDataSource(prefs: prefs);
  final alerts = <CareAlert>[];
  late final VehicleCareMonitor monitor;

  void emit({int? step, int? odo, int speed = 0, int? range}) {
    link.emit(
      VehicleTelemetry(
        fuelStep: step,
        odometerTenths: odo,
        speedKmh: speed,
        rangeKm: range,
      ),
    );
    async.flushMicrotasks();
  }

  void tank(double litres) => garage.current = Garage(
    bikes: [
      GarageBike(
        address: 'A',
        name: 'A',
        added: DateTime(2026),
        profile: VehicleProfile(tankLitres: litres, ratedKmpl: 40),
      ),
    ],
    selectedAddress: 'A',
  );

  void reconnect() {
    link
      ..setStatus(VehicleLinkStatus.disconnected)
      ..setStatus(VehicleLinkStatus.connected);
    async.flushMicrotasks();
  }
}

void main() {
  const oilDue = CareRecord(
    item: CareItem.engineOil,
    everyKm: 3000,
    doneOdometerTenths: 10000,
  );

  setUpAll(() {
    registerFallbackValue(const AddFillParams(odometerTenths: 0, full: true));
    registerFallbackValue(const BikeReading(t: 0));
  });

  void run(
    void Function(_Harness harness) body, {
    BikeReading? saved = const BikeReading(t: 0, fuelBars: 1),
    List<CareRecord> records = const [],
  }) => fakeAsync((async) {
    final harness = _Harness(async);
    final local = harness.local;
    final fills = <Fill>[];
    when(
      () => local.watchFills(bike: any(named: 'bike')),
    ).thenAnswer((_) => Stream.value([...fills]));
    when(
      () => local.reading(bike: any(named: 'bike')),
    ).thenAnswer((_) async => saved);
    when(
      () => local.records(bike: any(named: 'bike')),
    ).thenAnswer((_) async => records);
    when(
      () => local.addFill(
        bike: any(named: 'bike'),
        params: any(named: 'params'),
        t: any(named: 't'),
      ),
    ).thenAnswer((invocation) async {
      final params = invocation.namedArguments[#params] as AddFillParams;
      fills.add(
        Fill(
          id: 1,
          t: 1,
          odometerTenths: params.odometerTenths,
          full: params.full,
          auto: params.auto,
        ),
      );
      return 1;
    });
    when(
      () => local.saveReading(
        bike: any(named: 'bike'),
        reading: any(named: 'reading'),
      ),
    ).thenAnswer((_) async {});
    body(harness);
    async.flushMicrotasks();
  });

  test('a refuel short of the top bar is not logged as a full tank', () {
    run((h) {
      h.emit(step: 3, odo: 12340);
      h.async.elapse(const Duration(seconds: 10));
      h.emit(step: 3, odo: 12340);
      verify(
        () => h.local.addFill(
          bike: 'A',
          params: const AddFillParams(
            odometerTenths: 12340,
            full: false,
            auto: true,
          ),
          t: any(named: 't'),
        ),
      ).called(1);
    });
  });

  test('a refuel held for 10 s while standing logs an auto fill', () {
    run((h) {
      h.emit(step: 5, odo: 12340);
      h.async.elapse(const Duration(seconds: 9));
      h.emit(step: 5, odo: 12340);
      expect(h.alerts, isEmpty);
      h.async.elapse(const Duration(seconds: 1));
      h.emit(step: 5, odo: 12340);
      expect(h.alerts, [
        const CareAlert.refuel(odometerKm: 1234, fromBars: 1, toBars: 5),
      ]);
      verify(
        () => h.local.addFill(
          bike: 'A',
          params: const AddFillParams(
            odometerTenths: 12340,
            full: true,
            auto: true,
          ),
          t: any(named: 't'),
        ),
      ).called(1);
    });
  });

  test('no refuel while riding or when detection is off', () {
    run((h) {
      h.emit(step: 5, odo: 100, speed: 30);
      h.async.elapse(const Duration(seconds: 20));
      h.emit(step: 5, odo: 100, speed: 30);
      expect(h.alerts, isEmpty);
    });
    run((h) {
      h.prefs.values[PreferencesCareSettingsDataSource.refuelDetectKey] = false;
      h.emit(step: 5, odo: 100);
      h.async.elapse(const Duration(seconds: 10));
      h.emit(step: 5, odo: 100);
      expect(h.alerts, isEmpty);
      verifyNever(
        () => h.local.addFill(
          bike: any(named: 'bike'),
          params: any(named: 'params'),
          t: any(named: 't'),
        ),
      );
    });
  });

  test('an auto fill anchors a full tank', () {
    run((h) {
      h.emit(step: 5, odo: 12340);
      h.async.elapse(const Duration(seconds: 10));
      h.emit(step: 5, odo: 12340);
      h.async.flushMicrotasks();
      expect(h.garage.anchors, [
        (
          address: 'A',
          odometerTenths: 12340,
          litres: h.link.model.specs.tankLitres,
        ),
      ]);
    });
  });

  test('low range held for 30 s alerts once', () {
    run((h) {
      h
        ..tank(1)
        ..emit(step: 3, odo: 100);
      h.async.elapse(const Duration(seconds: 30));
      h.emit(step: 3, odo: 100);
      h.async.elapse(const Duration(seconds: 60));
      h.emit(step: 3, odo: 100);
      expect(h.alerts, [const CareAlert.lowFuel(rangeKm: 20, bars: 3)]);
    }, saved: const BikeReading(t: 0, fuelBars: 3));
  });

  test('low fuel uses the estimated range when the cluster sends none', () {
    run((h) {
      h.garage.current = Garage(
        bikes: [
          GarageBike(
            address: 'A',
            name: 'A',
            added: DateTime(2026),
            profile: const VehicleProfile(tankLitres: 2, ratedKmpl: 40),
          ),
        ],
        selectedAddress: 'A',
      );
      h.emit(step: 2, odo: 100);
      h.async.elapse(const Duration(seconds: 30));
      h.emit(step: 2, odo: 100);
      expect(h.alerts, [const CareAlert.lowFuel(rangeKm: 24, bars: 2)]);
    }, saved: const BikeReading(t: 0, fuelBars: 2));
  });

  test('a comfortable estimated range raises no low fuel alert', () {
    run((h) {
      h.emit(step: 4, odo: 100);
      h.async.elapse(const Duration(seconds: 40));
      h.emit(step: 4, odo: 100);
      expect(h.alerts, isEmpty);
    }, saved: const BikeReading(t: 0, fuelBars: 4));
  });

  test('the empty code raises low fuel and logs no fill', () {
    run((h) {
      h.emit(step: 1, odo: 100);
      h.async.elapse(const Duration(seconds: 1));
      h.emit(step: 15, odo: 100);
      h.async.elapse(const Duration(seconds: 30));
      h.emit(step: 15, odo: 100);
      expect(h.alerts, [const CareAlert.lowFuel(bars: 0)]);
      verifyNever(
        () => h.local.addFill(
          bike: any(named: 'bike'),
          params: any(named: 'params'),
          t: any(named: 't'),
        ),
      );
      verify(
        () => h.local.saveReading(
          bike: 'A',
          reading: any(
            named: 'reading',
            that: isA<BikeReading>().having((r) => r.fuelBars, 'fuelBars', 0),
          ),
        ),
      ).called(1);
    });
  });

  test('an empty gauge overrides the range the cluster still reports', () {
    run((h) {
      h.emit(step: 15, odo: 100, range: 142);
      h.async.elapse(const Duration(seconds: 30));
      h.emit(step: 15, odo: 100, range: 142);
      expect(h.alerts, [const CareAlert.lowFuel(bars: 0)]);
    }, saved: const BikeReading(t: 0, fuelBars: 0));
  });

  test('a refuel from empty to full is still logged', () {
    run((h) {
      h.emit(step: 5, odo: 100);
      h.async.elapse(const Duration(seconds: 10));
      h.emit(step: 5, odo: 100);
      expect(h.alerts, [
        const CareAlert.refuel(odometerKm: 10, fromBars: 0, toBars: 5),
      ]);
    }, saved: const BikeReading(t: 0, fuelBars: 0));
  });

  test('low fuel is silent when the alert is off', () {
    run((h) {
      h.prefs.values[PreferencesCareSettingsDataSource.lowFuelAlertKey] = false;
      h.emit(step: 1, odo: 100, range: 5);
      h.async.elapse(const Duration(seconds: 40));
      h.emit(step: 1, odo: 100, range: 5);
      expect(h.alerts, isEmpty);
    });
  });

  test('electric scooters skip fuel tracking', () {
    run((h) {
      h.link.model = VehicleModel.iqubeU829;
      h.emit(step: 1, odo: 100, range: 5);
      h.async.elapse(const Duration(seconds: 40));
      h.emit(step: 5, odo: 100, range: 5);
      expect(h.alerts, isEmpty);
      verify(
        () => h.local.saveReading(
          bike: 'A',
          reading: any(
            named: 'reading',
            that: isA<BikeReading>().having(
              (r) => r.fuelBars,
              'fuelBars',
              isNull,
            ),
          ),
        ),
      ).called(1);
    }, saved: null);
  });

  test('electric scooters only check EV care items', () {
    run((h) {
      h.link.model = VehicleModel.iqubeU829;
      h.emit(odo: 38800);
      expect(h.alerts, isEmpty);
      expect(h.link.sent, isEmpty);
    }, records: const [oilDue]);
  });

  test('due items flash on the display and notify once a day', () {
    run((h) {
      final frame = TextFrames.lineOne(
        value: 'OIL IN 120 KM',
        model: h.link.model,
      );
      h.emit(odo: 38800);
      expect(h.link.sent, [frame]);
      expect(h.alerts.single, isA<CareDueAlert>());
      expect(
        h.prefs.values[PreferencesCareSettingsDataSource.notifiedOnKey],
        '2026-11-06',
      );
      h.emit(odo: 38810);
      expect(h.link.sent, hasLength(1));

      h.async.elapse(VehicleCareMonitor.defaultFlash);
      expect(h.link.displayTextRestores, 1);

      h
        ..reconnect()
        ..emit(odo: 38800);
      expect(h.link.sent, [frame, frame]);
      expect(h.alerts, hasLength(1));

      h.async.elapse(const Duration(days: 1));
      h
        ..reconnect()
        ..emit(odo: 38800);
      expect(h.alerts, hasLength(2));
    }, records: const [oilDue]);
  });

  test('the care text holds the display text past the flash', () {
    run((h) {
      h.emit(odo: 38800);
      expect(h.link.holds, [
        VehicleCareMonitor.defaultFlash + VehicleCareMonitor.holdMargin,
      ]);
    }, records: const [oilDue]);
  });

  test('reminders off skips the due check', () {
    run((h) {
      h.prefs.values[PreferencesCareSettingsDataSource.remindersKey] = false;
      h.emit(odo: 38800);
      expect(h.alerts, isEmpty);
      expect(h.link.sent, isEmpty);
    }, records: const [oilDue]);
  });

  test('the display is left alone during navigation', () {
    run((h) {
      h.navigation.active = true;
      h.emit(odo: 38800);
      expect(h.link.sent, isEmpty);
      expect(h.link.holds, isEmpty);
      expect(h.alerts.single, isA<CareDueAlert>());
    }, records: const [oilDue]);
  });

  test('a failed text send still notifies and skips the restore', () {
    run((h) {
      h.link.failSend = true;
      h.emit(odo: 38800);
      h.async.elapse(VehicleCareMonitor.defaultFlash);
      expect(h.alerts.single, isA<CareDueAlert>());
      expect(h.link.displayTextRestores, 0);
    }, records: const [oilDue]);
  });

  test('readings are saved only when the fuel level or km changes', () {
    run((h) {
      h
        ..emit(step: 1, odo: 1000)
        ..emit(step: 1, odo: 1005)
        ..emit(step: 1, odo: 1010);
      verify(
        () => h.local.saveReading(
          bike: 'A',
          reading: any(named: 'reading'),
        ),
      ).called(2);
    });
  });

  test('telemetry is ignored while disconnected or without a bike', () {
    run((h) {
      h.link.linkStatus = VehicleLinkStatus.disconnected;
      h.emit(step: 1, odo: 1000);
      h.link.linkStatus = VehicleLinkStatus.connected;
      h.garage.current = h.garage.current.copyWith(selectedAddress: null);
      h.emit(step: 1, odo: 1000);
      verifyNever(() => h.local.reading(bike: any(named: 'bike')));
    });
  });

  test('stop ends the session and ignores later telemetry', () {
    run((h) {
      unawaited(h.monitor.stop());
      h.async.flushMicrotasks();
      h.emit(step: 1, odo: 1000);
      verifyNever(() => h.local.reading(bike: any(named: 'bike')));
    });
  });

  test('a storage failure is logged and the next reading still works', () {
    run((h) {
      var calls = 0;
      when(() => h.local.reading(bike: any(named: 'bike'))).thenAnswer((
        _,
      ) async {
        if (calls++ == 0) {
          throw StateError('db');
        }
        return null;
      });
      h
        ..emit(step: 1, odo: 1000)
        ..reconnect()
        ..emit(step: 1, odo: 1000);
      verify(
        () => h.local.saveReading(
          bike: 'A',
          reading: any(named: 'reading'),
        ),
      ).called(1);
    });
  });

  test('a storage failure recovers on the next frame without reconnecting', () {
    run((h) {
      var calls = 0;
      when(() => h.local.reading(bike: any(named: 'bike'))).thenAnswer((
        _,
      ) async {
        if (calls++ == 0) {
          throw StateError('db');
        }
        return null;
      });
      h
        ..emit(step: 1, odo: 1000)
        ..emit(step: 1, odo: 1000);
      verify(
        () => h.local.saveReading(
          bike: 'A',
          reading: any(named: 'reading'),
        ),
      ).called(1);
    });
  });

  test('the low fuel limit uses the saved setting', () {
    run((h) {
      h.prefs.values[PreferencesCareSettingsDataSource.lowFuelKmKey] = '40';
      h
        ..tank(1.75)
        ..emit(step: 3, odo: 100);
      h.async.elapse(const Duration(seconds: 30));
      h.emit(step: 3, odo: 100);
      expect(h.alerts, [const CareAlert.lowFuel(rangeKm: 35, bars: 3)]);
      expect(const CareSettings().lowFuelKm, 25);
    }, saved: const BikeReading(t: 0, fuelBars: 3));
  });

  test('a burst of frames keeps one write in flight and only the latest', () {
    run((h) {
      final gate = Completer<void>();
      final saved = <int?>[];
      when(
        () => h.local.saveReading(
          bike: any(named: 'bike'),
          reading: any(named: 'reading'),
        ),
      ).thenAnswer((invocation) async {
        saved.add(
          (invocation.namedArguments[#reading] as BikeReading).odometerTenths,
        );
        if (saved.length == 1) {
          await gate.future;
        }
      });
      h
        ..emit(step: 1, odo: 1000)
        ..emit(step: 1, odo: 2000)
        ..emit(step: 1, odo: 3000)
        ..emit(step: 1, odo: 4000);
      expect(saved, [1000]);
      gate.complete();
      h.async.flushMicrotasks();
      expect(saved, [1000, 4000]);
      verify(() => h.local.reading(bike: 'A')).called(1);
    });
  });

  test('dispose waits for the write in flight and closes the alerts', () async {
    final link = FakeVehicleLink();
    final local = MockLocal();
    final gate = Completer<void>();
    when(
      () => local.reading(bike: any(named: 'bike')),
    ).thenAnswer((_) async => null);
    when(
      () => local.records(bike: any(named: 'bike')),
    ).thenAnswer((_) async => const []);
    when(
      () => local.saveReading(
        bike: any(named: 'bike'),
        reading: any(named: 'reading'),
      ),
    ).thenAnswer((_) => gate.future);
    final monitor = VehicleCareMonitor(
      link: link,
      local: local,
      settings: PreferencesCareSettingsDataSource(
        prefs: InMemoryPreferencesStore(),
      ),
      garage: FakeGarageStore(selected: 'A'),
      navigation: FakeNavigationActivity(),
      anchors: CareFuelAnchorSync(
        local: local,
        garage: FakeGarageStore(selected: 'A'),
        link: link,
      ),
    )..start();
    final closed = monitor.alerts.isEmpty;
    link.emit(const VehicleTelemetry(fuelStep: 1, odometerTenths: 1000));
    await Future<void>.delayed(Duration.zero);
    var disposed = false;
    final disposing = monitor.dispose().then((_) => disposed = true);
    await Future<void>.delayed(Duration.zero);
    expect(disposed, isFalse);
    gate.complete();
    await disposing;
    expect(await closed, isTrue);
    link.emit(const VehicleTelemetry(fuelStep: 1, odometerTenths: 2000));
    await Future<void>.delayed(Duration.zero);
    verify(
      () => local.saveReading(
        bike: any(named: 'bike'),
        reading: any(named: 'reading'),
      ),
    ).called(1);
  });
}
