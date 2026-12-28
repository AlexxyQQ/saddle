import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_ride_activity_store.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/garage_store.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_link.dart';
import 'package:saddle/features/analytics/data/data_sources/local/ride_local_data_source.dart';
import 'package:saddle/features/analytics/data/data_sources/local/ride_settings_data_source.dart';
import 'package:saddle/features/analytics/data/data_sources/remote/ride_place_data_source.dart';
import 'package:saddle/features/analytics/data/enums/location_signal.dart';
import 'package:saddle/features/analytics/data/services/vehicle_ride_recorder.dart';
import 'package:saddle/features/analytics/domain/entities/geo_fix.dart';
import 'package:saddle/features/analytics/domain/enums/location_fix.dart';
import 'package:saddle/features/ride_assist/domain/services/navigation_session.dart';

class _Link extends Fake implements IVehicleLink {
  final connection = StreamController<VehicleLinkStatus>.broadcast(sync: true);
  @override
  VehicleLinkStatus currentStatus = VehicleLinkStatus.disconnected;
  @override
  VehicleTelemetry currentTelemetry = const VehicleTelemetry();
  @override
  Stream<VehicleTelemetry> get telemetry => const Stream.empty();
  @override
  Stream<VehicleLinkStatus> get status => connection.stream;
  @override
  VehicleModel get currentModel => VehicleModel.fallback;

  void change(VehicleLinkStatus next) {
    currentStatus = next;
    connection.add(next);
  }
}

class _Places extends Fake implements IRidePlaceDataSource {
  final opened = <StreamController<GeoFix>>[];
  final signals = StreamController<LocationSignal>.broadcast(sync: true);
  bool reopenable = true;
  int cancelled = 0;

  @override
  Stream<GeoFix> watchFixes() {
    final controller = StreamController<GeoFix>(
      sync: true,
      onCancel: () async {
        cancelled++;
      },
    );
    opened.add(controller);
    return controller.stream;
  }

  @override
  Stream<LocationSignal> watchSignals() => signals.stream;

  @override
  bool canReopenFixes() => reopenable;

  @override
  Future<String?> placeHere() async => null;

  void emit() => opened.last.add(
    const GeoFix(t: 0, latitude: 27.7, longitude: 85.3, accuracyM: 5),
  );

  void fail() => opened.last.addError(StateError('no location'));

  Future<void> dispose() => signals.close();
}

class _Local extends Mock implements IRideLocalDataSource {}

class _Garage extends Mock implements IGarageStore {}

class _Settings extends Mock implements IRideSettingsDataSource {}

class _Nav extends Mock implements INavigationSession {}

void main() {
  late _Link link;
  late _Places places;
  late _Settings settings;

  void run(void Function(FakeAsync time, VehicleRideRecorder recorder) body) =>
      fakeAsync((time) {
        final garage = _Garage();
        when(() => garage.current).thenReturn(const Garage());
        final recorder = VehicleRideRecorder(
          link: link,
          navigation: _Nav(),
          local: _Local(),
          settings: settings,
          places: places,
          garage: garage,
          activity: InMemoryRideActivityStore(),
          clock: () => DateTime.utc(2026).add(time.elapsed),
        )..start();
        link.change(VehicleLinkStatus.connected);
        time.flushMicrotasks();
        body(time, recorder);
        unawaited(recorder.stop());
        unawaited(places.dispose());
        time.flushMicrotasks();
      });

  void wait(FakeAsync time, int seconds) {
    time
      ..elapse(Duration(seconds: seconds))
      ..flushMicrotasks();
  }

  setUp(() {
    link = _Link();
    places = _Places();
    settings = _Settings();
    when(settings.recordRides).thenReturn(true);
  });

  test('tracks as soon as the vehicle connects, before the first tick', () {
    run((time, recorder) {
      expect(places.opened, hasLength(1));
      expect(recorder.locationFix, LocationFix.searching);
    });
  });

  test('does not track when ride recording is off', () {
    when(settings.recordRides).thenReturn(false);
    run((time, recorder) {
      wait(time, 60);
      expect(places.opened, isEmpty);
    });
  });

  test('retries a failing location stream with a capped backoff', () {
    run((time, recorder) {
      for (final delay in [2, 4, 8, 16, 30, 30]) {
        final count = places.opened.length;
        places.fail();
        expect(recorder.locationFix, LocationFix.unavailable);
        wait(time, delay - 1);
        expect(places.opened, hasLength(count));
        wait(time, 1);
        expect(places.opened, hasLength(count + 1));
      }
    });
  });

  test('reopens a stream that ends and starts the backoff over on a fix', () {
    run((time, recorder) {
      places.fail();
      wait(time, 2);
      places.emit();
      unawaited(places.opened.last.close());
      time.flushMicrotasks();
      expect(recorder.locationFix, LocationFix.unavailable);
      wait(time, 2);
      expect(places.opened, hasLength(3));
    });
  });

  test('a fix on the live stream cancels the pending retry', () {
    run((time, recorder) {
      places
        ..fail()
        ..emit();
      wait(time, 20);
      expect(places.opened, hasLength(1));
    });
  });

  test('reopens a silent stream only when that is safe', () {
    run((time, recorder) {
      places.reopenable = false;
      wait(time, 120);
      expect(places.opened, hasLength(1));
      expect(places.cancelled, 0);
      places.reopenable = true;
      wait(time, 60);
      expect(places.opened.length, greaterThan(1));
      expect(places.cancelled, places.opened.length - 1);
    });
  });

  test('keeps a broken stream that cannot be reopened until it can', () {
    run((time, recorder) {
      places
        ..reopenable = false
        ..fail();
      wait(time, 10);
      expect(places.opened, hasLength(1));
      places.reopenable = true;
      places.signals.add(LocationSignal.retry);
      time.flushMicrotasks();
      expect(places.opened, hasLength(2));
    });
  });

  test('a retry signal leaves a delivering stream alone', () {
    run((time, recorder) {
      places.emit();
      places.signals.add(LocationSignal.retry);
      expect(places.opened, hasLength(1));
    });
  });

  test('an upgrade signal replaces even a delivering stream', () {
    run((time, recorder) {
      places.emit();
      places.signals.add(LocationSignal.upgrade);
      time.flushMicrotasks();
      expect(places.cancelled, 1);
      expect(places.opened, hasLength(2));
    });
  });

  test('disconnecting stops tracking and any pending retry', () {
    run((time, recorder) {
      places.fail();
      link.change(VehicleLinkStatus.disconnected);
      time.flushMicrotasks();
      wait(time, 60);
      places.signals.add(LocationSignal.upgrade);
      expect(places.opened, hasLength(1));
      expect(places.cancelled, 1);
      expect(recorder.locationFix, LocationFix.off);
    });
  });
}
