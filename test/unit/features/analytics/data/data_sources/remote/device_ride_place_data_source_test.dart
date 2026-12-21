import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/services/lifecycle/domain/enums/app_lifecycle_status.dart';
import 'package:saddle/features/analytics/data/data_sources/remote/device_ride_place_data_source.dart';
import 'package:saddle/features/analytics/data/enums/location_signal.dart';

import '../../../../../../helpers/fake_app_lifecycle.dart';

class _Geo extends GeolocatorPlatform {
  LocationPermission permission = LocationPermission.whileInUse;
  bool enabled = true;
  final services = StreamController<ServiceStatus>.broadcast();
  final positions = StreamController<Position>.broadcast();
  LocationSettings? settings;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<bool> isLocationServiceEnabled() async => enabled;

  @override
  Stream<ServiceStatus> getServiceStatusStream() => services.stream;

  @override
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) {
    settings = locationSettings;
    return positions.stream;
  }

  Future<void> dispose() async {
    await services.close();
    await positions.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late GeolocatorPlatform original;
  late _Geo geo;
  late FakeAppLifecycle lifecycle;

  DeviceRidePlaceDataSource dataSource() =>
      DeviceRidePlaceDataSource(lifecycle: lifecycle);

  setUp(() {
    original = GeolocatorPlatform.instance;
    geo = _Geo();
    GeolocatorPlatform.instance = geo;
    lifecycle = FakeAppLifecycle()..emit(AppLifecycleStatus.resumed);
  });

  tearDown(() async {
    GeolocatorPlatform.instance = original;
    await geo.dispose();
    await lifecycle.dispose();
  });

  for (final denied in [true, false]) {
    test(
      denied
          ? 'watching fixes fails when permission is missing'
          : 'watching fixes fails when location services are off',
      () async {
        if (denied) {
          geo.permission = LocationPermission.denied;
        } else {
          geo.enabled = false;
        }
        await expectLater(
          dataSource().watchFixes(),
          emitsInOrder([emitsError(isA<PermissionException>()), emitsDone]),
        );
      },
    );
  }

  test('a stream opened while visible holds the foreground service', () async {
    final source = dataSource();
    final sub = source.watchFixes().listen((_) {});
    await pumpEventQueue();

    expect(
      (geo.settings! as AndroidSettings).foregroundNotificationConfig,
      isNotNull,
    );
    expect(source.canReopenFixes(), isTrue);
    lifecycle.emit(AppLifecycleStatus.paused);
    expect(source.canReopenFixes(), isFalse);
    await sub.cancel();
  });

  test('a stream opened in the background is upgraded on resume', () async {
    lifecycle.emit(AppLifecycleStatus.paused);
    final source = dataSource();
    final signals = <LocationSignal>[];
    final watching = source.watchSignals().listen(signals.add);
    final sub = source.watchFixes().listen((_) {});
    await pumpEventQueue();

    expect(
      (geo.settings! as AndroidSettings).foregroundNotificationConfig,
      isNull,
    );
    expect(source.canReopenFixes(), isTrue);
    lifecycle
      ..emit(AppLifecycleStatus.hidden)
      ..emit(AppLifecycleStatus.inactive)
      ..emit(AppLifecycleStatus.resumed);
    geo.services
      ..add(ServiceStatus.disabled)
      ..add(ServiceStatus.enabled);
    await pumpEventQueue();

    expect(signals, [LocationSignal.upgrade, LocationSignal.retry]);
    await sub.cancel();
    await watching.cancel();
  });
}
