import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/error/typedef.dart';
import 'package:saddle/core/services/vehicle/data/helpers/weather_frames.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_ambient_conditions_store.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_call_activity.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_navigation_activity.dart';
import 'package:saddle/core/services/vehicle/domain/entities/ambient_conditions.dart';
import 'package:saddle/core/services/vehicle/domain/entities/paired_vehicle.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_display_settings.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_call_state.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_screen.dart';
import 'package:saddle/core/services/vehicle/domain/enums/weather_kind.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_display_settings_store.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_link.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_ready_task.dart';
import 'package:saddle/features/weather/data/services/vehicle_weather_sync.dart';
import 'package:saddle/features/weather/domain/entities/weather_conditions.dart';
import 'package:saddle/features/weather/domain/entities/weather_report.dart';
import 'package:saddle/features/weather/domain/repositories/weather_repository.dart';

class _Link implements IVehicleLink {
  final statuses = StreamController<VehicleLinkStatus>.broadcast(sync: true);
  final tasks = <IVehicleReadyTask>[];
  final sent = <List<int>>[];
  VehicleModel model = VehicleModel.ntorqU812;
  VehicleLinkStatus linkStatus = VehicleLinkStatus.connected;

  @override
  VehicleLinkStatus get currentStatus => linkStatus;

  @override
  Stream<VehicleLinkStatus> get status => statuses.stream;

  @override
  VehicleTelemetry get currentTelemetry => const VehicleTelemetry();

  @override
  Stream<VehicleTelemetry> get telemetry => const Stream.empty();

  @override
  String? get currentAddress => null;

  @override
  Stream<List<int>> get inboundFrames => const Stream.empty();

  @override
  VehicleModel get currentModel => model;

  @override
  Stream<VehicleModel> get models => const Stream.empty();

  @override
  Stream<VehicleModel> get ready => const Stream.empty();

  @override
  void addReadyTask({required IVehicleReadyTask task}) => tasks.add(task);

  @override
  Future<void> connect({required PairedVehicle vehicle}) async {}

  @override
  Future<void> disconnect() async {}

  @override
  Future<void> redialNow() async {}

  @override
  Future<void> dispose() async {}

  @override
  Future<void> send({required List<int> frame}) async => sent.add(frame);

  @override
  Future<void> sendAll({
    required List<List<int>> frames,
    Duration gap = Duration.zero,
  }) async => sent.addAll(frames);

  @override
  Future<void> sendStatus({
    int times = 1,
    Duration gap = Duration.zero,
  }) async {}

  @override
  Future<void> reloadVehicle() async {}

  @override
  Future<void> sendDisplayText() async {}

  @override
  Future<void> sendHeldText({
    required List<int> frame,
    required Duration hold,
  }) => send(frame: frame);

  @override
  Future<bool> startFindMe() async => false;

  @override
  void pauseCycle({required Duration maxPause}) {}

  @override
  void resumeCycle() {}

  Future<void> close() => statuses.close();

  Future<void> becomeReady() =>
      tasks.single.onReady(link: this, model: currentModel);
}

class _Repository implements IWeatherRepository {
  Either<Failure, WeatherReport> result = const Right(
    WeatherReport(
      conditions: WeatherConditions(
        kind: WeatherKind.rain,
        temperatureC: 24,
        rainPercent: 80,
        aqi: 312,
      ),
      place: 'Indiranagar',
    ),
  );
  final asked = <({bool weather, bool place})>[];

  @override
  ResultFuture<WeatherReport> current({
    required bool weather,
    required bool place,
  }) async {
    asked.add((weather: weather, place: place));
    return result;
  }
}

class _Settings implements IVehicleDisplaySettingsStore {
  VehicleDisplaySettings value = const VehicleDisplaySettings();

  @override
  VehicleDisplaySettings read() => value;

  @override
  Future<void> save({required VehicleDisplaySettings settings}) async =>
      value = settings;
}

void main() {
  const interval = Duration(minutes: 15);
  late _Link link;
  late _Repository repository;
  late _Settings settings;
  late InMemoryNavigationActivity navigation;
  late InMemoryAmbientConditionsStore ambient;
  late InMemoryCallActivity calls;
  late VehicleWeatherSync sync;

  final weatherScreen = WeatherFrames.screen(screen: VehicleScreen.weather);
  final homeScreen = WeatherFrames.screen(screen: VehicleScreen.home);
  List<int> weatherFrame(VehicleModel model) => WeatherFrames.weather(
    model: model,
    kind: WeatherKind.rain,
    aqi: 312,
    rainPercent: 80,
    description: 'Rain',
  );
  final placeFrame = WeatherFrames.location(place: 'Indiranagar');

  setUp(() {
    link = _Link();
    repository = _Repository();
    settings = _Settings();
    navigation = InMemoryNavigationActivity();
    ambient = InMemoryAmbientConditionsStore();
    calls = InMemoryCallActivity();
    sync = VehicleWeatherSync(
      link: link,
      repository: repository,
      settings: settings,
      navigation: navigation,
      ambient: ambient,
      calls: calls,
    )..start();
  });

  tearDown(() async {
    await sync.stop();
    await link.close();
  });

  test('registers once as a ready task', () {
    sync.start();
    expect(link.tasks, [sync]);
  });

  test(
    'on ready switches to the weather screen, then weather and place',
    () async {
      await link.becomeReady();
      await pumpEventQueue();
      expect(link.sent, [
        weatherScreen,
        weatherFrame(VehicleModel.ntorqU812),
        placeFrame,
      ]);
      expect(sync.weatherScreenOn, isTrue);
    },
  );

  test('weather never takes the screen from a call', () async {
    calls.update(state: VehicleCallState.accepted);
    await link.becomeReady();
    await pumpEventQueue();
    expect(link.sent, isEmpty);
    expect(sync.weatherScreenOn, isFalse);
  });

  test('feeds the temperature to the status frame and templates', () async {
    await link.becomeReady();
    await pumpEventQueue();
    expect(
      ambient.current,
      const AmbientConditions(
        temperatureC: 24,
        description: 'Rain',
        aqi: 312,
        place: 'Indiranagar',
      ),
    );
  });

  test('repeats every 15 minutes while connected', () {
    fakeAsync((async) {
      unawaited(link.becomeReady());
      async.flushMicrotasks();
      expect(repository.asked, hasLength(1));
      async.elapse(interval);
      expect(repository.asked, hasLength(2));
      link.statuses.add(VehicleLinkStatus.disconnected);
      async.elapse(interval * 2);
      expect(repository.asked, hasLength(2));
    });
  });

  test('a display without weather gets only the place name', () async {
    link.model = VehicleModel.apacheU449;
    await link.becomeReady();
    await pumpEventQueue();
    expect(link.sent, [placeFrame]);
  });

  test('the Raider gets weather without the screen switch', () async {
    link.model = VehicleModel.raider;
    await link.becomeReady();
    await pumpEventQueue();
    expect(link.sent, [weatherFrame(VehicleModel.raider), placeFrame]);
  });

  test(
    'a display without location gets nothing but keeps the temperature',
    () async {
      link.model = VehicleModel.iqubeU347;
      await link.becomeReady();
      await pumpEventQueue();
      expect(link.sent, isEmpty);
      expect(ambient.current.temperatureC, 24);
    },
  );

  test('settings toggles choose what is fetched and sent', () async {
    settings.value = const VehicleDisplaySettings(showWeather: false);
    await link.becomeReady();
    await pumpEventQueue();
    expect(repository.asked.single, (weather: false, place: true));
    expect(link.sent, [placeFrame]);
    settings.value = const VehicleDisplaySettings(
      showWeather: false,
      showPlace: false,
    );
    await sync.refresh();
    expect(repository.asked, hasLength(1));
    expect(ambient.current, const AmbientConditions());
  });

  test('weather is held back during a turn, then sent after it', () async {
    navigation.update(active: true);
    await link.becomeReady();
    await pumpEventQueue();
    expect(link.sent, [placeFrame]);
    navigation.update(active: false);
    await pumpEventQueue();
    expect(link.sent.skip(1), [
      weatherScreen,
      weatherFrame(VehicleModel.ntorqU812),
      placeFrame,
    ]);
  });

  test(
    'a starting turn switches the display back to the home screen',
    () async {
      await link.becomeReady();
      await pumpEventQueue();
      link.sent.clear();
      navigation.update(active: true);
      await pumpEventQueue();
      expect(link.sent, [homeScreen]);
      expect(sync.weatherScreenOn, isFalse);
    },
  );

  test('a failed refresh sends nothing', () async {
    repository.result = const Left(Failure.unknown());
    await link.becomeReady();
    await pumpEventQueue();
    expect(link.sent, isEmpty);
  });

  test('nothing is sent while disconnected', () async {
    link.linkStatus = VehicleLinkStatus.disconnected;
    await sync.refresh();
    expect(link.sent, isEmpty);
    expect(ambient.current.temperatureC, 24);
  });
}
