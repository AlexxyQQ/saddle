import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/services/lifecycle/domain/enums/app_lifecycle_status.dart';
import 'package:saddle/core/services/logger/data/app_logger.dart';
import 'package:saddle/core/services/vehicle/data/helpers/frame_crypto.dart';
import 'package:saddle/core/services/vehicle/data/helpers/music_frames.dart';
import 'package:saddle/core/services/vehicle/data/helpers/smart_xonnect_protocol.dart';
import 'package:saddle/core/services/vehicle/data/helpers/social_frames.dart';
import 'package:saddle/core/services/vehicle/data/helpers/status_frames.dart';
import 'package:saddle/core/services/vehicle/data/helpers/text_frames.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_ambient_conditions_store.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_call_activity.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_message_counts_store.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_navigation_activity.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_ride_activity_store.dart';
import 'package:saddle/core/services/vehicle/data/reactive_ble_vehicle_link.dart';
import 'package:saddle/core/services/vehicle/domain/entities/ambient_conditions.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage_bike.dart';
import 'package:saddle/core/services/vehicle/domain/entities/message_counts.dart';
import 'package:saddle/core/services/vehicle/domain/entities/now_playing.dart';
import 'package:saddle/core/services/vehicle/domain/entities/paired_vehicle.dart';
import 'package:saddle/core/services/vehicle/domain/entities/phone_status.dart';
import 'package:saddle/core/services/vehicle/domain/entities/ride_activity.dart';
import 'package:saddle/core/services/vehicle/domain/entities/social_counts.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_display_settings.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/display_pin.dart';
import 'package:saddle/core/services/vehicle/domain/enums/music_playback.dart';
import 'package:saddle/core/services/vehicle/domain/enums/ride_location_state.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_call_state.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/now_playing_source.dart';
import 'package:saddle/core/services/vehicle/domain/paired_vehicle_store.dart';
import 'package:saddle/core/services/vehicle/domain/phone_status_source.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_display_settings_store.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_link.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_ready_task.dart';

import '../../../../helpers/fake_app_lifecycle.dart';
import '../../../features/care/helpers/fake_garage_store.dart';

class MockBle extends Mock implements FlutterReactiveBle {}

class MockService extends Mock implements Service {}

class MockCharacteristic extends Mock implements Characteristic {}

class FakePhone implements IPhoneStatusSource {
  PhoneStatus value = const PhoneStatus(
    batteryPercent: 85,
    signalLevel: 3,
    networkType: 4,
  );

  bool hang = false;

  @override
  Future<PhoneStatus> read() =>
      hang ? Completer<PhoneStatus>().future : Future.value(value);
}

class HungTask implements IVehicleReadyTask {
  @override
  Future<void> onReady({
    required IVehicleLink link,
    required VehicleModel model,
  }) => Completer<void>().future;
}

class ThrowingGarageStore extends FakeGarageStore {
  bool failReads = false;

  @override
  Garage get current =>
      failReads ? throw StateError('garage unreadable') : super.current;
}

class FakeDisplaySettings implements IVehicleDisplaySettingsStore {
  VehicleDisplaySettings value = const VehicleDisplaySettings();

  @override
  VehicleDisplaySettings read() => value;

  @override
  Future<void> save({required VehicleDisplaySettings settings}) async =>
      value = settings;
}

class FakePairedStore implements IPairedVehicleStore {
  PairedVehicle? value;

  @override
  PairedVehicle? read() => value;

  @override
  Future<void> save({required PairedVehicle vehicle}) async => value = vehicle;
}

class FakeNowPlaying implements INowPlayingSource {
  final tracks = StreamController<NowPlaying?>.broadcast();

  @override
  Stream<NowPlaying?> watch() => tracks.stream;

  Future<void> close() => tracks.close();
}

class RecordingLogger implements ILoggerService {
  final debugs = <String>[];
  final warnings = <String>[];

  @override
  void debug(String message, {String? name}) => debugs.add(message);

  @override
  void info(String message, {String? name}) {}

  @override
  void warning(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String? name,
  }) => warnings.add(message);

  @override
  void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String? name,
  }) => warnings.add(message);
}

class RecordingTask implements IVehicleReadyTask {
  final calls = <VehicleModel>[];

  @override
  Future<void> onReady({
    required IVehicleLink link,
    required VehicleModel model,
  }) async => calls.add(model);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const vehicle = PairedVehicle(address: '01', name: 'TVS');
  const interval = Duration(milliseconds: 40);
  const firstRetry = Duration(milliseconds: 20);
  const retry = Duration(milliseconds: 120);
  const setupTimeout = Duration(milliseconds: 300);
  late ReactiveBleVehicleLink link;
  late FakeAppLifecycle lifecycle;
  late InMemoryNavigationActivity navigation;
  late InMemoryCallActivity calls;
  late FakeNowPlaying music;
  late InMemoryMessageCountsStore messageCounts;
  late FakePhone phone;
  late InMemoryRideActivityStore rideActivity;
  late MockBle ble;
  late MockService service;
  late MockCharacteristic writer;
  late MockCharacteristic notify;
  late StreamController<BleStatus> adapter;
  late StreamController<List<int>> notifications;
  late List<StreamController<ConnectionStateUpdate>> attempts;
  late List<List<int>> writes;
  late List<bool> writeModes;
  late List<VehicleLinkStatus> statuses;
  late List<VehicleTelemetry> updates;
  late FakeDisplaySettings display;
  late FakePairedStore paired;
  late InMemoryAmbientConditionsStore ambient;
  late ThrowingGarageStore garage;
  late DateTime now;
  List<int> statusFrame(VehicleModel model) => StatusFrames.encode(
    model: model,
    phone: const PhoneStatus(
      batteryPercent: 85,
      signalLevel: 3,
      networkType: 4,
    ),
    now: now,
  );

  StreamController<ConnectionStateUpdate> current() => attempts.last;

  void update(DeviceConnectionState state) => current().add(
    ConnectionStateUpdate(
      deviceId: vehicle.address,
      connectionState: state,
      failure: null,
    ),
  );

  Future<void> settle([Duration wait = Duration.zero]) =>
      Future<void>.delayed(wait);

  setUp(() {
    now = DateTime(2026, 11, 4, 21, 5, 7);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    ble = MockBle();
    service = MockService();
    writer = MockCharacteristic();
    notify = MockCharacteristic();
    adapter = StreamController.broadcast();
    notifications = StreamController.broadcast();
    attempts = [];
    writes = [];
    writeModes = [];
    statuses = [];
    updates = [];
    display = FakeDisplaySettings();
    paired = FakePairedStore();
    ambient = InMemoryAmbientConditionsStore();
    garage = ThrowingGarageStore();
    when(() => ble.status).thenReturn(BleStatus.ready);
    when(() => ble.statusStream).thenAnswer((_) async* {
      yield ble.status;
      yield* adapter.stream;
    });
    when(
      () => ble.connectToDevice(
        id: vehicle.address,
        connectionTimeout: any(named: 'connectionTimeout'),
      ),
    ).thenAnswer((_) {
      final attempt = StreamController<ConnectionStateUpdate>();
      attempts.add(attempt);
      return attempt.stream;
    });
    when(
      () => ble.requestMtu(deviceId: vehicle.address, mtu: 512),
    ).thenAnswer((_) async => 512);
    when(
      () => ble.discoverAllServices(vehicle.address),
    ).thenAnswer((_) async {});
    when(
      () => ble.getDiscoveredServices(vehicle.address),
    ).thenAnswer((_) async => [service]);
    when(() => ble.clearGattCache(vehicle.address)).thenAnswer((_) async {});
    when(() => service.id).thenReturn(SmartXonnectProtocol.service);
    when(() => service.characteristics).thenReturn([writer, notify]);
    when(() => writer.id).thenReturn(Uuid.parse('5352'));
    when(() => writer.isWritableWithResponse).thenReturn(true);
    when(() => writer.isWritableWithoutResponse).thenReturn(false);
    when(() => notify.id).thenReturn(Uuid.parse('5354'));
    when(() => notify.isNotifiable).thenReturn(true);
    when(() => notify.isIndicatable).thenReturn(false);
    when(() => notify.subscribe()).thenAnswer((_) => notifications.stream);
    when(
      () => writer.write(any(), withResponse: any(named: 'withResponse')),
    ).thenAnswer((invocation) async {
      writes.add(invocation.positionalArguments.single as List<int>);
      writeModes.add(invocation.namedArguments[#withResponse] as bool);
    });
    navigation = InMemoryNavigationActivity();
    calls = InMemoryCallActivity();
    rideActivity = InMemoryRideActivityStore();
    music = FakeNowPlaying();
    messageCounts = InMemoryMessageCountsStore();
    phone = FakePhone();
    lifecycle = FakeAppLifecycle();
    link = ReactiveBleVehicleLink(
      lifecycle: lifecycle,
      navigation: navigation,
      calls: calls,
      nowPlaying: music,
      messageCounts: messageCounts,
      rideActivity: rideActivity,
      ble: ble,
      phoneStatus: phone,
      displaySettings: display,
      pairedStore: paired,
      ambient: ambient,
      garage: garage,
      statusInterval: interval,
      setupTimeout: setupTimeout,
      firstRetry: firstRetry,
      retry: retry,
      adapterTimeout: const Duration(milliseconds: 10),
      writeTimeout: const Duration(milliseconds: 50),
      readyTaskTimeout: const Duration(milliseconds: 60),
      phoneStatusTimeout: const Duration(milliseconds: 30),
      clock: () => now,
    );
    link.status.listen(statuses.add);
    link.telemetry.listen(updates.add);
  });

  tearDown(() async {
    debugDefaultTargetPlatformOverride = null;
    await link.disconnect();
    await adapter.close();
    await notifications.close();
    await music.close();
    await lifecycle.dispose();
  });

  Future<void> connectNow({PairedVehicle target = vehicle}) async {
    final connecting = link.connect(vehicle: target);
    await settle(const Duration(milliseconds: 15));
    update(DeviceConnectionState.connected);
    await connecting;
  }

  test(
    'sets up the display, repeats the status frame and folds telemetry',
    () async {
      await connectNow();
      expect(link.currentStatus, VehicleLinkStatus.connected);
      verify(
        () => ble.requestMtu(deviceId: vehicle.address, mtu: 512),
      ).called(1);
      notifications
        ..add([0x5a, 0x10, 8])
        ..add([0x5a, 0x11, 0, 0, 2]);
      final deadline = DateTime.now().add(const Duration(seconds: 2));
      while (writes.length < 3 && DateTime.now().isBefore(deadline)) {
        await settle(interval);
      }
      expect(writes.length, greaterThanOrEqualTo(3));
      expect(writes.every((frame) => listEquals(frame, writes.first)), isTrue);
      expect(writeModes.toSet(), {true});
      expect(updates, [
        const VehicleTelemetry(speedKmh: 8),
        const VehicleTelemetry(speedKmh: 8, serviceReminder: 2),
      ]);
    },
  );

  test('disconnect stops searching, writing and listening', () async {
    await connectNow();
    await link.disconnect();
    final written = writes.length;
    await settle(interval * 3);
    expect(writes, hasLength(written));
    expect(statuses, [
      VehicleLinkStatus.connecting,
      VehicleLinkStatus.connected,
      VehicleLinkStatus.disconnected,
    ]);
    expect(current().hasListener, isFalse);
    expect(notifications.hasListener, isFalse);
    expect(adapter.hasListener, isFalse);
    expect(lifecycle.hasListener, isFalse);
  });

  test('a dropped link searches again and reconnects on its own', () async {
    await connectNow();
    update(DeviceConnectionState.disconnected);
    await settle();
    expect(link.currentStatus, VehicleLinkStatus.connecting);
    await settle(firstRetry * 2);
    expect(attempts, hasLength(2));
    update(DeviceConnectionState.connected);
    await settle();
    expect(link.currentStatus, VehicleLinkStatus.connected);
  });

  test('reopening a paired session keeps its active connection', () async {
    final connecting = link.connect(vehicle: vehicle);
    await settle();
    update(DeviceConnectionState.connected);
    await connecting;
    await link.connect(vehicle: vehicle);
    expect(attempts, hasLength(1));
    expect(link.currentStatus, VehicleLinkStatus.connected);
  });

  test(
    'resuming during backoff retries the paired address immediately',
    () async {
      final connecting = link.connect(vehicle: vehicle);
      await settle();
      update(DeviceConnectionState.disconnected);
      await connecting;
      lifecycle.emit(AppLifecycleStatus.resumed);
      await settle();
      expect(attempts, hasLength(2));
    },
  );

  test(
    'iOS keeps a pending connection through background suspension',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final connecting = link.connect(vehicle: vehicle);
      await settle();
      lifecycle.emit(AppLifecycleStatus.paused);
      await settle(setupTimeout + firstRetry * 2);
      expect(attempts, hasLength(1));
      verify(() => ble.connectToDevice(id: vehicle.address)).called(1);
      lifecycle.emit(AppLifecycleStatus.resumed);
      await link.disconnect();
      await connecting;
    },
  );

  test('a vehicle out of range keeps the search going with backoff', () async {
    final connecting = link.connect(vehicle: vehicle);
    await settle();
    update(DeviceConnectionState.disconnected);
    await connecting;
    expect(link.currentStatus, VehicleLinkStatus.connecting);
    await settle(firstRetry * 2);
    expect(attempts, hasLength(2));
    update(DeviceConnectionState.disconnected);
    await settle(firstRetry * 2);
    expect(attempts, hasLength(2));
    await settle(retry);
    expect(attempts, hasLength(3));
  });

  test('redialNow skips the backoff wait when the vehicle shows up', () async {
    final connecting = link.connect(vehicle: vehicle);
    await settle();
    update(DeviceConnectionState.disconnected);
    await connecting;
    await settle(firstRetry * 2);
    update(DeviceConnectionState.disconnected);
    await settle();
    expect(attempts, hasLength(2));

    await link.redialNow();
    await settle();

    expect(attempts, hasLength(3));
  });

  test('redialNow does nothing without a wanted vehicle', () async {
    await link.redialNow();
    await settle();

    expect(attempts, isEmpty);
  });

  test('a setup that never answers is retried, not failed', () async {
    when(
      () => writer.write(any(), withResponse: any(named: 'withResponse')),
    ).thenAnswer((_) => Completer<void>().future);
    final connecting = link.connect(vehicle: vehicle);
    await settle();
    update(DeviceConnectionState.connected);
    await connecting;
    expect(link.currentStatus, VehicleLinkStatus.connecting);
    await settle(firstRetry * 2);
    expect(attempts, hasLength(2));
  });

  test('a stale service cache is cleared before the next attempt', () async {
    when(() => service.characteristics).thenReturn([notify]);
    final connecting = link.connect(vehicle: vehicle);
    await settle();
    update(DeviceConnectionState.connected);
    await connecting;
    verify(() => ble.clearGattCache(vehicle.address)).called(1);
    expect(link.currentStatus, VehicleLinkStatus.connecting);
  });

  test('a refused MTU request still connects', () async {
    when(
      () => ble.requestMtu(deviceId: vehicle.address, mtu: 512),
    ).thenThrow(Exception('refused'));
    await connectNow();
    expect(link.currentStatus, VehicleLinkStatus.connected);
  });

  test('a display that only takes writes without response is served', () async {
    when(() => writer.isWritableWithResponse).thenReturn(false);
    when(() => writer.isWritableWithoutResponse).thenReturn(true);
    await connectNow();
    expect(writeModes.toSet(), {false});
  });

  test('Bluetooth off at connect is reported', () async {
    when(() => ble.status).thenReturn(BleStatus.poweredOff);
    await expectLater(
      link.connect(vehicle: vehicle),
      throwsA(
        isA<BluetoothException>().having(
          (e) => e.reason,
          'reason',
          BluetoothFailureReason.poweredOff,
        ),
      ),
    );
    expect(attempts, isEmpty);
    expect(link.currentStatus, VehicleLinkStatus.disconnected);
  });

  test('Bluetooth switched off and on again reconnects', () async {
    await connectNow();
    adapter.add(BleStatus.poweredOff);
    await settle();
    expect(link.currentStatus, VehicleLinkStatus.connecting);
    expect(attempts.first.hasListener, isFalse);
    adapter.add(BleStatus.ready);
    await settle();
    expect(attempts, hasLength(2));
    update(DeviceConnectionState.connected);
    await settle();
    expect(link.currentStatus, VehicleLinkStatus.connected);
  });

  test('the status frame carries the real phone values', () async {
    await connectNow();
    expect(writes.first, statusFrame(VehicleModel.fallback));
  });

  test('the status frame carries the weather temperature', () async {
    ambient.update(conditions: const AmbientConditions(temperatureC: 27));
    await connectNow();
    expect(
      writes.first,
      StatusFrames.encode(
        model: VehicleModel.fallback,
        phone: const PhoneStatus(
          batteryPercent: 85,
          signalLevel: 3,
          networkType: 4,
        ),
        now: now,
        temperatureC: 27,
      ),
    );
  });

  test('on ready sends the rider name and lines, then runs tasks', () async {
    display.value = const VehicleDisplaySettings(
      riderName: 'Ayaan',
      lineOne: 'Hello',
      lineTwo: 'Ride safe',
    );
    final task = RecordingTask();
    link.addReadyTask(task: task);
    final readies = <VehicleModel>[];
    link.ready.listen(readies.add);
    await connectNow();
    await settle(const Duration(milliseconds: 5));
    expect(writes.take(4).toList(), [
      statusFrame(VehicleModel.fallback),
      TextFrames.riderName(name: 'Ayaan'),
      TextFrames.lineOne(value: 'Hello'),
      TextFrames.lineTwo(value: 'Ride safe'),
    ]);
    expect(readies, [VehicleModel.fallback]);
    expect(task.calls, [VehicleModel.fallback]);
  });

  test('a hung ready task does not starve the ones after it', () async {
    final next = RecordingTask();
    link
      ..addReadyTask(task: HungTask())
      ..addReadyTask(task: next);
    await connectNow();
    await settle(const Duration(milliseconds: 150));
    expect(next.calls, [VehicleModel.fallback]);
  });

  test('a frame that cannot be processed is logged and ignored', () {
    final logger = RecordingLogger();
    return AppLogger.runWith(
      logger: logger,
      body: () async {
        await connectNow();
        garage.failReads = true;
        notifications.add([0x5a, 0x10, 8]);
        await settle();
        garage.failReads = false;
        expect(logger.warnings, contains('Inbound frame ignored'));
        expect(link.currentStatus, VehicleLinkStatus.connected);
      },
    );
  });

  test('a hung phone status read does not stop the heartbeat', () async {
    await connectNow();
    phone.hang = true;
    await settle(interval * 2);
    final written = writes.length;
    await settle(interval * 8);
    expect(writes.length, greaterThan(written));
    expect(link.currentStatus, VehicleLinkStatus.connected);
  });

  group('reloadVehicle', () {
    test('forgets the model when no bike is stored any more', () async {
      paired.value = vehicle.copyWith(model: VehicleModel.raider);
      await link.reloadVehicle();
      expect(link.currentModel, VehicleModel.raider);
      paired.value = null;
      await link.reloadVehicle();
      expect(link.currentModel, VehicleModel.fallback);
    });

    test('ignores another bike while a link is connected', () async {
      await connectNow();
      paired.value = const PairedVehicle(
        address: '02',
        name: 'Other',
        model: VehicleModel.raider,
      );
      await link.reloadVehicle();
      expect(link.currentModel, VehicleModel.fallback);
      expect(link.currentAddress, vehicle.address);
    });
  });

  test('detecting the model keeps a bike renamed after connecting', () async {
    paired.value = vehicle;
    garage.current = Garage(
      bikes: [
        GarageBike(
          address: vehicle.address,
          name: 'Renamed',
          added: now,
          bleName: vehicle.name,
        ),
      ],
      selectedAddress: vehicle.address,
    );
    await connectNow();
    notifications.add([
      0x5a,
      0x16,
      0,
      0,
      0,
      0,
      7,
      0x17,
      0x1e,
      0,
      0x45,
      0,
      0,
      0x96,
      0x96,
      0x23,
      0,
      0,
      0,
      0xff,
    ]);
    await settle();
    expect(paired.value?.name, 'Renamed');
    expect(paired.value?.model, VehicleModel.ntorqSmartXonnect);
    expect(paired.value?.detected, isTrue);
  });

  group('range token', () {
    final speedometer = [0x5a, 0x10, 0, 0, 0, 0, 5];
    final speedometer2 = [0x5a, 0x11, 0, 0, 1];

    Future<void> ride({required VehicleProfile profile}) async {
      garage.current = Garage(
        bikes: [
          GarageBike(
            address: vehicle.address,
            name: vehicle.name,
            added: now,
            profile: profile,
          ),
        ],
        selectedAddress: vehicle.address,
      );
      display.value = const VehicleDisplaySettings(lineOne: '{range}');
      await connectNow();
      notifications.add(speedometer);
      await settle(interval * 2.5);
    }

    bool sent(String line) => writes.any(
      (frame) => listEquals(frame, TextFrames.lineOne(value: line)),
    );

    test(
      'odometer updates the range stream and display between bars',
      () async {
        final ranges = <int?>[];
        final subscription = link.rangeEstimates.listen(
          (estimate) => ranges.add(estimate?.km),
        );
        addTearDown(subscription.cancel);
        await ride(profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40));
        now = now.add(const Duration(seconds: 60));
        notifications.add([0x5a, 0x10, 45, 0, 0, 40, 5]);
        await settle(interval * 2.5);
        expect(ranges, [180, 176]);
        expect(link.currentRangeEstimate?.km, 176);
        expect(sent('176'), isTrue);
      },
    );

    test('closing the attempt emits the cleared range', () async {
      await ride(profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40));
      expect(updates.last.rangeEstimate, isNotNull);
      update(DeviceConnectionState.disconnected);
      await settle();
      expect(updates.last.rangeEstimate, isNull);
      expect(link.currentTelemetry.rangeEstimate, isNull);
    });

    test(
      'line one shows the range estimated from the garage profile',
      () async {
        await ride(profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40));
        expect(sent('180'), isTrue);
      },
    );

    test(
      'line two waits for navigation and restores the latest range',
      () async {
        navigation.update(active: true);
        await ride(profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40));
        final rangeFrame = TextFrames.lineTwo(value: '180 km');
        expect(writes, isNot(contains(equals(rangeFrame))));
        expect(sent('180'), isFalse);
        notifications.add([0x5a, 0x10, 0, 0, 1, 144, 5]);
        await settle(interval * 2.5);
        final latest = TextFrames.lineTwo(value: '140 km');
        expect(writes, isNot(contains(equals(latest))));
        expect(sent('140'), isFalse);
        navigation.update(active: false);
        await settle(interval * 2.5);
        expect(
          writes.where((frame) => listEquals(frame, latest)),
          hasLength(1),
        );
        expect(sent('140'), isTrue);
      },
    );

    test(
      'continuous range refreshes and yields to navigation and calls',
      () async {
        await ride(profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40));
        final range = TextFrames.lineTwo(value: '180 km');
        display.value = const VehicleDisplaySettings(
          lineOne: '{range}',
          pinnedDisplay: DisplayPin.range,
        );
        writes.clear();
        await settle(interval * 2.5);
        expect(writes.where((frame) => listEquals(frame, range)), isNotEmpty);

        navigation.update(active: true);
        writes.clear();
        await settle(interval * 2.5);
        expect(writes.where((frame) => listEquals(frame, range)), isEmpty);

        calls.update(state: VehicleCallState.ringing);
        navigation.update(active: false);
        writes.clear();
        await settle(interval * 2.5);
        expect(writes.where((frame) => listEquals(frame, range)), isEmpty);

        calls.update(state: VehicleCallState.accepted);
        writes.clear();
        await settle(interval * 2.5);
        expect(writes.where((frame) => listEquals(frame, range)), isEmpty);

        calls.update(state: VehicleCallState.ended);
        writes.clear();
        await settle(interval * 3.5);
        expect(
          writes.where((frame) => listEquals(frame, range)).length,
          greaterThanOrEqualTo(2),
        );
      },
    );

    test('without a pin the unchanged range is sent only once', () async {
      await ride(profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40));
      writes.clear();
      await settle(interval * 3.5);
      expect(
        writes,
        isNot(contains(equals(TextFrames.lineTwo(value: '180 km')))),
      );
    });

    test('a pinned clock takes line two and keeps being sent', () async {
      await ride(profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40));
      display.value = const VehicleDisplaySettings(
        pinnedDisplay: DisplayPin.clock,
      );
      writes.clear();
      await settle(interval * 3.5);
      final clock = TextFrames.lineTwo(value: '9 05 PM');
      expect(
        writes.where((frame) => listEquals(frame, clock)).length,
        greaterThanOrEqualTo(2),
      );
    });

    test('a queued refresh yields when navigation starts', () async {
      await ride(profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40));
      writes.clear();
      final refresh = link.sendDisplayText();
      navigation.update(active: true);
      await refresh;
      expect(sent('180'), isFalse);
      expect(
        writes,
        isNot(contains(equals(TextFrames.lineTwo(value: '180 km')))),
      );
    });

    test('line two carries the ride marker while recording', () async {
      await ride(profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40));
      rideActivity.update(
        activity: const RideActivity(
          recording: true,
          location: RideLocationState.fixed,
        ),
      );
      await link.sendDisplayText();
      expect(writes.last, TextFrames.lineTwo(value: '180 km R G'));
      rideActivity.update(
        activity: const RideActivity(
          recording: true,
          location: RideLocationState.lost,
        ),
      );
      await link.sendDisplayText();
      expect(writes.last, TextFrames.lineTwo(value: '180 km R'));
      rideActivity.update(activity: const RideActivity());
      await link.sendDisplayText();
      expect(writes.last, TextFrames.lineTwo(value: '180 km'));
    });

    test('reconnect restores the available range', () async {
      await ride(profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40));
      update(DeviceConnectionState.disconnected);
      await settle(firstRetry + const Duration(milliseconds: 15));
      writes.clear();
      update(DeviceConnectionState.connected);
      await settle(const Duration(milliseconds: 20));
      expect(writes, contains(equals(TextFrames.lineTwo(value: '180 km'))));
    });

    test('coalesces range changes between status ticks', () async {
      await ride(profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40));
      writes.clear();
      for (final tenths in [390, 400, 410]) {
        notifications.add([0x5a, 0x10, 0, 0, tenths >> 8, tenths & 0xFF, 5]);
      }
      await settle(interval * 2.5);
      final rangeWrites = writes.where((frame) => frame[1] == 0x63);
      expect(rangeWrites, [TextFrames.lineTwo(value: '139 km')]);
    });

    test('a learned mileage from the profile is used', () async {
      await ride(
        profile: const VehicleProfile(
          tankLitres: 5,
          ratedKmpl: 40,
          learnedKmpl: 50,
        ),
      );
      expect(sent('225'), isTrue);
    });

    test('the calculation wins over the cluster range', () async {
      await ride(profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40));
      notifications.add([0x5a, 0x19, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 120]);
      await settle(interval * 2.5);
      expect(link.currentRangeEstimate?.km, 180);
      expect(sent('120'), isFalse);
    });

    Future<void> drop() async {
      update(DeviceConnectionState.disconnected);
      await settle(firstRetry + const Duration(milliseconds: 15));
      update(DeviceConnectionState.connected);
      await settle(const Duration(milliseconds: 20));
    }

    List<int> reading({required int tenths, required int bars}) => [
      0x5a,
      0x10,
      0,
      0,
      tenths >> 8,
      tenths & 0xFF,
      bars,
    ];

    test('the anchor is persisted once, not on every frame', () async {
      await ride(profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40));
      for (var tenths = 1; tenths <= 20; tenths++) {
        notifications.add(reading(tenths: tenths, bars: 5));
      }
      await settle(interval);
      expect(garage.anchors, [
        (address: vehicle.address, odometerTenths: 0, litres: 4.5),
      ]);
    });

    test('a reconnect keeps the range and takes off the distance', () async {
      await ride(profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40));
      notifications.add(reading(tenths: 100, bars: 5));
      await drop();
      expect(link.currentRangeEstimate, isNull);
      notifications.add(speedometer2);
      await settle(interval);
      expect(link.currentRangeEstimate, isNull);
      notifications.add(reading(tenths: 1100, bars: 3));
      await settle(interval);
      expect(link.currentRangeEstimate?.km, 70);
    });

    test('a restarted app restores the range from the anchor', () async {
      await ride(
        profile: const VehicleProfile(
          tankLitres: 5,
          ratedKmpl: 40,
          fuelAnchorOdometerTenths: 0,
          fuelAnchorLitres: 3.5,
        ),
      );
      expect(link.currentRangeEstimate?.km, 140);
    });

    test('a fill added to the profile reaches the live estimate', () async {
      await ride(profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40));
      await garage.setFuelAnchor(
        address: vehicle.address,
        odometerTenths: 0,
        litres: 4,
      );
      notifications.add(reading(tenths: 0, bars: 5));
      await settle(interval);
      expect(link.currentRangeEstimate?.km, 160);
    });

    test('a failed anchor write is logged and the range stays', () async {
      garage.failAnchors = true;
      await ride(profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40));
      expect(link.currentRangeEstimate?.km, 180);
    });
  });

  group('now playing', () {
    const song = NowPlaying(
      title: 'Blinding Lights',
      artist: 'The Weeknd',
      playing: true,
    );
    const short = NowPlaying(title: 'Hey', artist: 'Adele', playing: true);
    final shortLine = TextFrames.lineOne(value: 'Hey  Adele');
    final hello = TextFrames.lineOne(value: 'Hello');
    final range = TextFrames.lineTwo(value: '180 km');

    Future<void> ride({String lineOne = 'Hello'}) async {
      garage.current = Garage(
        bikes: [
          GarageBike(
            address: vehicle.address,
            name: vehicle.name,
            added: now,
            profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40),
          ),
        ],
        selectedAddress: vehicle.address,
      );
      display.value = VehicleDisplaySettings(lineOne: lineOne);
      await connectNow();
      notifications.add([0x5a, 0x10, 0, 0, 0, 0, 5]);
      await settle(const Duration(milliseconds: 5));
    }

    Future<void> play(NowPlaying? track) async {
      writes.clear();
      music.tracks.add(track);
      await settle(const Duration(milliseconds: 5));
    }

    bool sent(List<int> frame) => writes.any((item) => listEquals(item, frame));

    test('a playing track takes line one, the range stays on two', () async {
      await ride();
      await play(song);
      expect(sent(TextFrames.lineOne(value: 'Blinding Lights')), isTrue);
      await settle(interval * 1.5);
      expect(sent(range), isTrue);
      expect(sent(hello), isFalse);
    });

    test('a short track and artist share one line', () async {
      await ride();
      await play(short);
      expect(sent(shortLine), isTrue);
    });

    test('a long track pages on to the artist on the next tick', () async {
      await ride();
      await play(song);
      await settle(interval * 1.5);
      expect(sent(TextFrames.lineOne(value: 'The Weeknd')), isTrue);
    });

    test('a paused track gives line one back to the template', () async {
      await ride();
      await play(song);
      await play(song.copyWith(playing: false));
      expect(sent(hello), isTrue);
    });

    test('a stopped player clears line one without a template', () async {
      await ride(lineOne: '');
      await play(song);
      await play(null);
      expect(sent(TextFrames.lineOne(value: '')), isTrue);
    });

    test('active navigation keeps the track off line one', () async {
      navigation.update(active: true);
      await ride();
      await play(short);
      await settle(interval * 1.5);
      expect(sent(shortLine), isFalse);
      navigation.update(active: false);
      await link.sendDisplayText();
      expect(sent(shortLine), isTrue);
    });

    test('a call keeps the track off line one', () async {
      await ride();
      calls.update(state: VehicleCallState.ringing);
      await play(short);
      await settle(interval * 1.5);
      expect(sent(shortLine), isFalse);
      expect(sent(range), isFalse);
    });

    test('disconnect stops following the player', () async {
      await ride();
      expect(music.tracks.hasListener, isTrue);
      await link.disconnect();
      expect(music.tracks.hasListener, isFalse);
    });
  });

  group('held text', () {
    const care = [0x5a, 0x70, 1];
    const hold = Duration(seconds: 10);
    final hello = TextFrames.lineOne(value: 'Hello');

    setUp(() {
      display.value = const VehicleDisplaySettings(lineOne: 'Hello');
    });

    Future<void> holdCare() async {
      await connectNow();
      await settle(const Duration(milliseconds: 5));
      writes.clear();
      await link.sendHeldText(frame: care, hold: hold);
    }

    bool sentHello() => writes.any((frame) => listEquals(frame, hello));

    test('periodic display text skips while the text is held', () async {
      await holdCare();
      expect(writes, [care]);
      await settle(interval * 2.5);
      expect(sentHello(), isFalse);
    });

    test('the lines come back on the first tick after the hold', () async {
      await holdCare();
      now = now.add(hold);
      await settle(interval * 1.5);
      expect(sentHello(), isTrue);
    });

    test('a reconnect inside the hold keeps the held text', () async {
      await holdCare();
      update(DeviceConnectionState.disconnected);
      await settle(firstRetry + const Duration(milliseconds: 15));
      update(DeviceConnectionState.connected);
      await settle(const Duration(milliseconds: 20));
      expect(link.currentStatus, VehicleLinkStatus.connected);
      expect(sentHello(), isFalse);
    });

    test('sendDisplayText ends the hold', () async {
      await holdCare();
      await link.sendDisplayText();
      expect(writes.last, hello);
    });

    test('a failed held send releases the hold', () async {
      await expectLater(
        link.sendHeldText(frame: care, hold: hold),
        throwsA(isA<BluetoothException>()),
      );
      await connectNow();
      await settle(const Duration(milliseconds: 5));
      expect(sentHello(), isTrue);
    });
  });

  group('Raider firmware', () {
    Future<List<int>> firstWrite(PairedVehicle target) async {
      await connectNow(target: target);
      return writes.first;
    }

    List<int> legacy() => FrameCrypto.xor(
      frame: statusFrame(VehicleModel.raider),
      key: FrameCrypto.raiderKey,
    );

    test('a renamed Raider is judged by its Bluetooth name', () async {
      expect(
        await firstWrite(
          const PairedVehicle(
            address: '01',
            name: 'My Raider',
            bleName: 'TVSRDB1',
            model: VehicleModel.raider,
          ),
        ),
        statusFrame(VehicleModel.raider),
      );
    });

    test('a pre-2023 Bluetooth name XORs every frame', () async {
      expect(
        await firstWrite(
          const PairedVehicle(
            address: '01',
            name: 'TVSRDB1',
            bleName: 'TVSRDA1',
            model: VehicleModel.raider,
          ),
        ),
        legacy(),
      );
    });

    test('without a Bluetooth name the saved name is used', () async {
      expect(
        await firstWrite(
          const PairedVehicle(
            address: '01',
            name: 'TVSRDB1',
            model: VehicleModel.raider,
          ),
        ),
        statusFrame(VehicleModel.raider),
      );
    });
  });

  test('sendAll is never interleaved by other writes', () async {
    await connectNow();
    await settle(const Duration(milliseconds: 5));
    writes.clear();
    final batch = [
      [0x5a, 0x40, 1],
      [0x5a, 0x40, 2],
      [0x5a, 0x40, 3],
    ];
    final all = link.sendAll(
      frames: batch,
      gap: const Duration(milliseconds: 30),
    );
    final single = link.send(frame: [0x5a, 0x41]);
    await Future.wait([all, single]);
    final first = writes.indexWhere((f) => listEquals(f, batch.first));
    expect(writes.sublist(first, first + 3), batch);
    expect(writes.indexWhere((f) => listEquals(f, [0x5a, 0x41])), first + 3);
  });

  group('single connection', () {
    test('overlapping connects dial the vehicle once', () async {
      when(() => ble.status).thenReturn(BleStatus.unknown);
      final first = link.connect(vehicle: vehicle);
      final second = link.connect(vehicle: vehicle);
      await settle();
      adapter.add(BleStatus.ready);
      await settle(const Duration(milliseconds: 5));
      expect(attempts, hasLength(1));
      update(DeviceConnectionState.connected);
      await Future.wait([first, second]);
      expect(link.currentStatus, VehicleLinkStatus.connected);
      expect(statuses, [
        VehicleLinkStatus.connecting,
        VehicleLinkStatus.connected,
      ]);
    });

    Future<void> failStatusWrites(int count) async {
      var left = count;
      when(
        () => writer.write(any(), withResponse: any(named: 'withResponse')),
      ).thenAnswer((_) async {
        if (left > 0) {
          left--;
          throw Exception('busy');
        }
      });
      await settle(interval * (count + 2));
    }

    test('a passing write failure keeps the link', () async {
      await connectNow();
      await failStatusWrites(ReactiveBleVehicleLink.maxStatusFailures - 1);
      expect(link.currentStatus, VehicleLinkStatus.connected);
      expect(attempts, hasLength(1));
    });

    test('repeated write failures reconnect', () async {
      await connectNow();
      await failStatusWrites(ReactiveBleVehicleLink.maxStatusFailures);
      await settle(firstRetry * 2);
      expect(attempts, hasLength(2));
    });

    test('a new attempt waits for the old connection to be released', () async {
      final released = Completer<void>();
      when(
        () => ble.connectToDevice(
          id: vehicle.address,
          connectionTimeout: any(named: 'connectionTimeout'),
        ),
      ).thenAnswer((_) {
        final attempt = StreamController<ConnectionStateUpdate>(
          onCancel: () => released.future,
        );
        attempts.add(attempt);
        return attempt.stream;
      });
      await connectNow();
      notifications.addError(StateError('notify'));
      await settle(firstRetry * 3);
      expect(attempts, hasLength(1));
      released.complete();
      await settle();
      expect(attempts, hasLength(2));
    });
  });

  test('writes fail when the display is not ready', () async {
    await expectLater(
      link.send(frame: [0x5a, 0x40]),
      throwsA(isA<BluetoothException>()),
    );
  });

  test('a write that never answers times out', () async {
    await connectNow();
    when(
      () => writer.write(any(), withResponse: any(named: 'withResponse')),
    ).thenAnswer((_) => Completer<void>().future);
    await expectLater(
      link.send(frame: [0x5a, 0x40]),
      throwsA(isA<BluetoothException>()),
    );
  });

  test('a picked XOR model encodes every write in one place', () async {
    const picked = PairedVehicle(
      address: '01',
      name: 'TVS',
      model: VehicleModel.ntorqU716,
    );
    await connectNow(target: picked);
    expect(link.currentModel, VehicleModel.ntorqU716);
    expect(
      writes.first,
      FrameCrypto.xor(
        frame: statusFrame(VehicleModel.ntorqU716),
        key: VehicleModel.ntorqU716.txXor,
      ),
    );
  });

  test('Auto detects the SmartXonnect display and remembers it', () async {
    paired.value = vehicle;
    final models = <VehicleModel>[];
    link.models.listen(models.add);
    final inbound = <List<int>>[];
    link.inboundFrames.listen(inbound.add);
    await connectNow();
    final race = [
      0x5a,
      0x16,
      0,
      0,
      0,
      0,
      7,
      0x17,
      0x1e,
      0,
      0x45,
      0,
      0,
      0x96,
      0x96,
      0x23,
      0,
      0,
      0,
      0xff,
    ];
    notifications.add(race);
    await settle();
    expect(inbound, [race]);
    expect(link.currentModel, VehicleModel.ntorqSmartXonnect);
    expect(models, [VehicleModel.ntorqSmartXonnect]);
    expect(
      paired.value,
      vehicle.copyWith(model: VehicleModel.ntorqSmartXonnect, detected: true),
    );
    expect(updates.single.raceTopSpeedKmh, 69);
  });

  test('a reloaded pick switches the model without reconnecting', () async {
    await connectNow();
    paired.value = vehicle.copyWith(model: VehicleModel.raider);
    await link.reloadVehicle();
    expect(link.currentModel, VehicleModel.raider);
    expect(attempts, hasLength(1));
  });

  group('failures', () {
    late RecordingLogger logger;

    setUp(() => logger = RecordingLogger());

    Future<void> logged(Future<void> Function() body) =>
        AppLogger.runWith(logger: logger, body: body);

    test('an adapter status error is logged and the link stays up', () {
      return logged(() async {
        await connectNow();
        adapter.addError(StateError('adapter'));
        await settle();
        expect(logger.warnings, ['Bluetooth adapter status failed']);
        expect(link.currentStatus, VehicleLinkStatus.connected);
      });
    });

    test('a notification error is logged and the link reconnects', () {
      return logged(() async {
        await connectNow();
        notifications.addError(StateError('notify'));
        await settle();
        expect(logger.warnings, ['Display notifications failed']);
        expect(link.currentStatus, VehicleLinkStatus.connecting);
        await settle(firstRetry * 2);
        expect(attempts, hasLength(2));
        update(DeviceConnectionState.connected);
        await settle();
        expect(link.currentStatus, VehicleLinkStatus.connected);
      });
    });

    test('a failed cache clear is logged at debug level', () {
      when(() => service.characteristics).thenReturn([notify]);
      when(
        () => ble.clearGattCache(vehicle.address),
      ).thenThrow(Exception('busy'));
      return logged(() async {
        final connecting = link.connect(vehicle: vehicle);
        await settle();
        update(DeviceConnectionState.connected);
        await connecting;
        expect(logger.debugs, [startsWith('GATT cache not cleared')]);
        expect(link.currentStatus, VehicleLinkStatus.connecting);
      });
    });

    test('a failed cancel is logged at debug level', () {
      when(
        () => ble.connectToDevice(
          id: vehicle.address,
          connectionTimeout: any(named: 'connectionTimeout'),
        ),
      ).thenAnswer((_) {
        final attempt = StreamController<ConnectionStateUpdate>(
          onCancel: () => Future<void>.error(StateError('cancel')),
        );
        attempts.add(attempt);
        return attempt.stream;
      });
      return logged(() async {
        await connectNow();
        await link.disconnect();
        expect(logger.debugs, [startsWith('Bluetooth cancel failed')]);
        expect(link.currentStatus, VehicleLinkStatus.disconnected);
      });
    });
  });

  test(
    'a frame queued across a reconnect is not written on the new link',
    () async {
      const queued = [0x5a, 0x42];
      await connectNow();
      await settle(const Duration(milliseconds: 5));
      update(DeviceConnectionState.disconnected);
      await settle(firstRetry * 2);
      expect(attempts, hasLength(2));
      final gate = Completer<void>();
      when(
        () => writer.write(any(), withResponse: any(named: 'withResponse')),
      ).thenAnswer((invocation) async {
        writes.add(invocation.positionalArguments.single as List<int>);
        await gate.future;
      });
      update(DeviceConnectionState.connected);
      await settle();
      final sending = link.send(frame: queued);
      gate.complete();
      await expectLater(sending, throwsA(isA<BluetoothException>()));
      expect(writes.any((frame) => listEquals(frame, queued)), isFalse);
      await settle();
      expect(link.currentStatus, VehicleLinkStatus.connected);
    },
  );

  group('cluster controls', () {
    const apache = PairedVehicle(
      address: '01',
      name: 'TVS',
      model: VehicleModel.apacheRr310,
    );

    List<List<int>> statusWrites() =>
        writes.where((frame) => frame[1] == 0x4A).toList();

    test('find me flags exactly ten status frames', () async {
      await connectNow();
      expect(await link.startFindMe(), isTrue);
      await link.sendStatus(times: 14);
      final flagged = statusWrites().where((frame) => frame[17] == 1);
      expect(flagged, hasLength(StatusFrames.findMeFrameCount));
      await link.sendStatus();
      expect(statusWrites().last[17], 0);
    });

    test('find me is refused where the model has none', () async {
      await connectNow(target: apache);
      expect(await link.startFindMe(), isFalse);
      await link.sendStatus(times: 3);
      final plain = statusWrites().map(
        (frame) =>
            FrameCrypto.xor(frame: frame, key: VehicleModel.apacheRr310.txXor),
      );
      expect(plain.every((frame) => frame[17] == 0), isTrue);
    });

    test('find me needs a ready display', () async {
      await expectLater(link.startFindMe(), throwsA(isA<BluetoothException>()));
    });

    test('pausing stops cyclic writes and resuming restarts them', () async {
      display.value = const VehicleDisplaySettings(lineOne: 'Hello');
      await connectNow();
      await settle(interval * 2);
      link.pauseCycle(maxPause: const Duration(seconds: 5));
      await settle(interval);
      final paused = writes.length;
      await settle(interval * 6);
      expect(writes, hasLength(paused));
      expect(link.currentStatus, VehicleLinkStatus.connected);
      link.resumeCycle();
      await settle(interval * 3);
      expect(writes.length, greaterThan(paused));
      expect(writes.sublist(paused).any((frame) => frame[1] == 0x4C), isTrue);
    });

    test('a lost resume cannot stop the cycle for good', () async {
      await connectNow();
      link.pauseCycle(maxPause: interval * 2);
      await settle(interval);
      final paused = writes.length;
      await settle(interval * 6);
      expect(writes.length, greaterThan(paused));
      expect(link.currentStatus, VehicleLinkStatus.connected);
    });

    test('a pause never counts as missed status frames', () async {
      await connectNow();
      link.pauseCycle(maxPause: const Duration(seconds: 5));
      when(
        () => writer.write(any(), withResponse: any(named: 'withResponse')),
      ).thenAnswer((_) async => throw Exception('busy'));
      await settle(interval * 8);
      expect(link.currentStatus, VehicleLinkStatus.connected);
    });

    test(
      'a deliberate disconnect says goodbye where the model has it',
      () async {
        await connectNow(target: apache);
        await link.disconnect();
        expect(
          writes.last,
          FrameCrypto.encode(
            model: VehicleModel.apacheRr310,
            frame: StatusFrames.disconnect(model: VehicleModel.apacheRr310),
          ),
        );
      },
    );

    test('no goodbye frame on a model that has none', () async {
      await connectNow();
      await link.disconnect();
      expect(
        writes.any(
          (frame) => listEquals(
            frame,
            StatusFrames.disconnect(model: VehicleModel.ntorqU812),
          ),
        ),
        isFalse,
      );
    });

    test('a goodbye that never answers does not hold the teardown', () async {
      await connectNow(target: apache);
      when(
        () => writer.write(any(), withResponse: any(named: 'withResponse')),
      ).thenAnswer((_) => Completer<void>().future);
      final watch = Stopwatch()..start();
      await link.disconnect();
      expect(
        watch.elapsed,
        lessThan(ReactiveBleVehicleLink.goodbyeTimeout * 3),
      );
      expect(link.currentStatus, VehicleLinkStatus.disconnected);
    });
  });

  test('dispose stops the link and closes every stream', () async {
    final done = [
      link.status.isEmpty,
      link.telemetry.isEmpty,
      link.inboundFrames.isEmpty,
      link.models.isEmpty,
      link.ready.isEmpty,
    ];
    await connectNow();
    await link.dispose();
    await Future.wait(done);
    final written = writes.length;
    await settle(interval * 3);
    expect(writes, hasLength(written));
    expect(current().hasListener, isFalse);
    expect(notifications.hasListener, isFalse);
    expect(adapter.hasListener, isFalse);
  });

  group('native music and message counts', () {
    const jupiter = PairedVehicle(
      address: '01',
      name: 'TVS',
      model: VehicleModel.jupiterU279,
    );

    test(
      'native music sends title, artist and playback and yields line two when pinned',
      () async {
        display.value = const VehicleDisplaySettings(
          lineTwo: 'Ride',
          nativeMusic: true,
        );
        await connectNow(target: jupiter);
        await settle();
        writes.clear();
        music.tracks.add(
          const NowPlaying(
            title: 'Hello',
            artist: 'Adele',
            playing: true,
            volumePercent: 60,
          ),
        );
        await settle();
        expect(
          writes,
          containsAllInOrder([
            equals(
              MusicFrames.title(
                model: VehicleModel.jupiterU279,
                value: 'Hello',
              ),
            ),
            equals(
              MusicFrames.artist(
                model: VehicleModel.jupiterU279,
                value: 'Adele',
              ),
            ),
            equals(
              MusicFrames.playback(
                model: VehicleModel.jupiterU279,
                state: MusicPlayback.playing,
                volumePercent: 60,
              ),
            ),
          ]),
        );
        expect(
          writes.any((f) => listEquals(f, TextFrames.lineTwo(value: 'Ride'))),
          isFalse,
        );

        writes.clear();
        display.value = const VehicleDisplaySettings(
          pinnedDisplay: DisplayPin.clock,
          nativeMusic: true,
        );
        await link.sendDisplayText();
        expect(
          writes.any(
            (f) => listEquals(
              f,
              MusicFrames.artist(
                model: VehicleModel.jupiterU279,
                value: 'Adele',
              ),
            ),
          ),
          isFalse,
        );
        expect(
          writes.any(
            (f) => listEquals(f, TextFrames.lineTwo(value: '9 05 PM')),
          ),
          isTrue,
        );
      },
    );

    test(
      'message counts gate social frames, whatsapp token and unread sms',
      () async {
        const social = SocialCounts(
          whatsappMessages: 3,
          whatsappChats: 2,
          facebook: 1,
          instagram: 4,
        );
        display.value = const VehicleDisplaySettings(lineOne: 'WA {whatsapp}');
        phone.value = const PhoneStatus(
          batteryPercent: 85,
          signalLevel: 3,
          networkType: 4,
          unreadMessages: 5,
        );
        messageCounts.update(
          counts: const MessageCounts(social: social, unreadSms: 5),
        );
        await connectNow(target: jupiter);
        await settle();
        expect(writes.any((f) => f[0] == 0x5B && f[1] == 0x9C), isFalse);
        expect(
          writes.any(
            (f) => listEquals(
              f,
              TextFrames.lineOne(
                value: 'WA 3',
                model: VehicleModel.jupiterU279,
              ),
            ),
          ),
          isFalse,
        );

        writes.clear();
        display.value = const VehicleDisplaySettings(
          lineOne: 'WA {whatsapp}',
          messageCounts: true,
        );
        await link.sendDisplayText();
        expect(
          writes.any(
            (f) => listEquals(
              f,
              SocialFrames.encode(
                model: VehicleModel.jupiterU279,
                counts: social,
              ),
            ),
          ),
          isTrue,
        );
        expect(
          writes.any(
            (f) => listEquals(
              f,
              TextFrames.lineOne(
                value: 'WA 3',
                model: VehicleModel.jupiterU279,
              ),
            ),
          ),
          isTrue,
        );

        writes.clear();
        display.value = const VehicleDisplaySettings(lineOne: 'WA {whatsapp}');
        await link.sendDisplayText();
        expect(
          writes.any(
            (f) => listEquals(
              f,
              SocialFrames.encode(
                model: VehicleModel.jupiterU279,
                counts: const SocialCounts(),
              ),
            ),
          ),
          isTrue,
        );
      },
    );

    test(
      'unread sms in status frame follows the message counts toggle',
      () async {
        const raider = PairedVehicle(
          address: '01',
          name: 'TVS',
          bleName: 'TVS12B01',
          model: VehicleModel.raider,
        );
        phone.value = const PhoneStatus(
          batteryPercent: 85,
          signalLevel: 3,
          networkType: 4,
          unreadMessages: 7,
        );
        await connectNow(target: raider);
        await settle();
        writes.clear();
        await link.sendStatus();
        expect(writes.single[15], 0);

        writes.clear();
        display.value = const VehicleDisplaySettings(messageCounts: true);
        await link.sendStatus();
        expect(writes.single[15], 7);
      },
    );
  });
}
