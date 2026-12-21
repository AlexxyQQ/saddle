import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_ride_activity_store.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage.dart';
import 'package:saddle/core/services/vehicle/domain/entities/nav_step.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/maneuver.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/garage_store.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_link.dart';
import 'package:saddle/features/analytics/data/data_sources/local/ride_local_data_source.dart';
import 'package:saddle/features/analytics/data/data_sources/local/ride_settings_data_source.dart';
import 'package:saddle/features/analytics/data/data_sources/remote/ride_place_data_source.dart';
import 'package:saddle/features/analytics/data/services/vehicle_ride_recorder.dart';
import 'package:saddle/features/analytics/domain/entities/geo_fix.dart';
import 'package:saddle/features/analytics/domain/enums/location_fix.dart';
import 'package:saddle/features/analytics/domain/params/save_ride_params.dart';
import 'package:saddle/features/ride_assist/domain/services/navigation_session.dart';

import '../../helpers/analytics_fixture.dart';

class _Link extends Fake implements IVehicleLink {
  final readings = StreamController<VehicleTelemetry>.broadcast(sync: true);
  final connection = StreamController<VehicleLinkStatus>.broadcast(sync: true);
  @override
  VehicleLinkStatus currentStatus = VehicleLinkStatus.disconnected;
  @override
  VehicleTelemetry currentTelemetry = const VehicleTelemetry();
  @override
  Stream<VehicleTelemetry> get telemetry => readings.stream;
  @override
  Stream<VehicleLinkStatus> get status => connection.stream;
  @override
  VehicleModel get currentModel => VehicleModel.fallback;
  @override
  Future<void> dispose() async {
    unawaited(connection.close());
    unawaited(readings.close());
  }

  void update(int speed) {
    currentTelemetry = VehicleTelemetry(speedKmh: speed, rpm: 2000);
    readings.add(currentTelemetry);
  }
}

class _Local extends Mock implements IRideLocalDataSource {}

class _Garage extends Mock implements IGarageStore {}

class _Settings extends Mock implements IRideSettingsDataSource {}

class _Places extends Mock implements IRidePlaceDataSource {}

class _Nav extends Mock implements INavigationSession {}

void main() {
  setUpAll(() => registerFallbackValue(AnalyticsFixture.params));
  for (final idle in [false, true]) {
    test(
      idle
          ? 'stale telemetry expires and ten idle minutes end the ride'
          : 'a link drop between sampling ticks ends the ride',
      () => fakeAsync((time) {
        final link = _Link();
        final settings = _Settings();
        final places = _Places();
        final garage = _Garage();
        final local = _Local();
        final nav = _Nav();
        when(
          () => garage.current,
        ).thenReturn(const Garage(selectedAddress: 'bike'));
        when(
          () => local.adoptUnassigned(bike: 'bike'),
        ).thenAnswer((_) async {});
        when(settings.recordRides).thenReturn(true);
        final fixes = StreamController<GeoFix>.broadcast();
        when(places.watchFixes).thenAnswer((_) => fixes.stream);
        when(places.watchSignals).thenAnswer((_) => const Stream.empty());
        when(places.canReopenFixes).thenReturn(false);
        final firstFix = GeoFix(
          t: DateTime.utc(2026).millisecondsSinceEpoch + 70000,
          latitude: 27.7,
          longitude: 85.3,
          accuracyM: 5,
          speedMps: 1,
        );
        var placeCalls = 0;
        when(
          places.placeHere,
        ).thenAnswer((_) async => ++placeCalls == 1 ? 'Home' : 'Office');
        when(() => nav.current).thenReturn(
          const NavStep(
            instruction: 'Turn left',
            maneuver: Maneuver.left,
            distanceLeftM: 500,
            distanceToTurnM: 20,
            etaSeconds: 30,
          ),
        );
        SaveRideParams? saved;
        when(() => local.save(params: any(named: 'params'))).thenAnswer((
          invocation,
        ) async {
          saved = invocation.namedArguments[#params] as SaveRideParams;
          return 1;
        });
        final recorder =
            VehicleRideRecorder(
                link: link,
                navigation: nav,
                local: local,
                settings: settings,
                places: places,
                garage: garage,
                activity: InMemoryRideActivityStore(),
                clock: () => DateTime.utc(2026).add(time.elapsed),
              )
              ..start()
              ..start();
        void tick() => time.elapse(const Duration(seconds: 5));
        link.update(36);
        tick();
        expect(recorder.isRecording, isFalse);
        link
          ..currentStatus = VehicleLinkStatus.connected
          ..update(2);
        tick();
        expect(recorder.isRecording, isFalse);
        verify(places.watchFixes).called(1);
        verifyNever(() => local.save(params: any(named: 'params')));
        fixes.add(firstFix);
        time.flushMicrotasks();
        for (var i = 0; i < 13; i++) {
          link.update(3);
          tick();
        }
        expect(recorder.isRecording, isTrue);
        expect(recorder.locationFix, LocationFix.searching);
        fixes.add(
          GeoFix(
            t: DateTime.utc(2026).millisecondsSinceEpoch + 75000,
            latitude: 27.7001,
            longitude: 85.3,
            accuracyM: 5,
            speedMps: 3,
          ),
        );
        time.flushMicrotasks();
        expect(recorder.locationFix, LocationFix.good);
        if (idle) {
          tick();
          time.elapse(const Duration(minutes: 9, seconds: 50));
          expect(recorder.isRecording, isTrue);
          tick();
        } else {
          link.connection.add(VehicleLinkStatus.disconnected);
          link.connection.add(VehicleLinkStatus.connected);
        }
        time.flushMicrotasks();
        expect(recorder.isRecording, isFalse);
        expect(
          recorder.locationFix,
          idle ? LocationFix.off : LocationFix.searching,
        );
        if (idle) {
          verifyNever(places.watchFixes);
        } else {
          verify(places.watchFixes).called(1);
        }
        expect(saved?.route.first.latitude, 27.7);
        expect(saved?.route, hasLength(2));
        expect(saved?.samples.first.latitude, 27.7);
        expect(saved?.samples.first.longitude, 85.3);
        expect(saved?.bike, 'bike');
        expect(saved?.fromPlace, 'Home');
        expect(saved?.toPlace, 'Office');
        expect(saved?.turns.single.instruction, 'Turn left');
        expect(saved?.samples.length, idle ? 14 : 13);
        expect(saved?.samples[1].t, saved!.samples.first.t + 5000);
        if (idle) {
          expect(saved!.samples.last.rpm, isNull);
        }
        unawaited(recorder.stop());
        unawaited(link.dispose());
        unawaited(fixes.close());
        time.flushMicrotasks();
      }),
    );
  }
}
