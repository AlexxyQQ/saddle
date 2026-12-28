import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../core/services/logger/data/app_logger.dart';
import '../../../../core/services/vehicle/data/helpers/weather_frames.dart';
import '../../../../core/services/vehicle/domain/ambient_conditions_store.dart';
import '../../../../core/services/vehicle/domain/call_activity.dart';
import '../../../../core/services/vehicle/domain/entities/ambient_conditions.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_display_settings.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_family.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_link_status.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_model.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_screen.dart';
import '../../../../core/services/vehicle/domain/navigation_activity.dart';
import '../../../../core/services/vehicle/domain/vehicle_display_settings_store.dart';
import '../../../../core/services/vehicle/domain/vehicle_link.dart';
import '../../../../core/services/vehicle/domain/vehicle_ready_task.dart';
import '../../domain/entities/weather_report.dart';
import '../../domain/repositories/weather_repository.dart';
import '../../domain/services/weather_display_sync.dart';

@LazySingleton(as: IWeatherDisplaySync)
class VehicleWeatherSync implements IWeatherDisplaySync, IVehicleReadyTask {
  VehicleWeatherSync({
    required IVehicleLink link,
    required IWeatherRepository repository,
    required IVehicleDisplaySettingsStore settings,
    required INavigationActivity navigation,
    required IAmbientConditionsStore ambient,
    required ICallActivity calls,
    @ignoreParam Duration interval = WeatherFrames.interval,
  }) : _link = link,
       _repository = repository,
       _settings = settings,
       _navigation = navigation,
       _ambient = ambient,
       _calls = calls,
       _interval = interval;

  final IVehicleLink _link;
  final IWeatherRepository _repository;
  final IVehicleDisplaySettingsStore _settings;
  final INavigationActivity _navigation;
  final IAmbientConditionsStore _ambient;
  final ICallActivity _calls;
  final Duration _interval;

  StreamSubscription<VehicleLinkStatus>? _status;
  StreamSubscription<bool>? _turns;
  Timer? _timer;
  WeatherReport? _last;
  DateTime? _lastAt;
  bool _refreshing = false;
  bool _weatherScreenOn = false;

  bool get weatherScreenOn => _weatherScreenOn;

  @override
  void start() {
    if (_status != null) {
      return;
    }
    _link.addReadyTask(task: this);
    _status = _link.status.listen(
      _onStatus,
      onError: (Object error, StackTrace stack) => AppLogger.warning(
        'Weather link status stream failed',
        error: error,
        stackTrace: stack,
      ),
    );
    _turns = _navigation.changes.listen(
      _onNavigation,
      onError: (Object error, StackTrace stack) => AppLogger.warning(
        'Weather navigation stream failed',
        error: error,
        stackTrace: stack,
      ),
    );
  }

  @override
  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    final status = _status?.cancel();
    final turns = _turns?.cancel();
    _status = null;
    _turns = null;
    await status;
    await turns;
  }

  @override
  Future<void> onReady({
    required IVehicleLink link,
    required VehicleModel model,
  }) async {
    _weatherScreenOn = false;
    _timer?.cancel();
    _timer = Timer.periodic(_interval, (_) => unawaited(refresh()));
    unawaited(refresh());
  }

  @override
  Future<void> refresh() async {
    if (_refreshing) {
      return;
    }
    _refreshing = true;
    try {
      final settings = _readSettings();
      if (!settings.showWeather && !settings.showPlace) {
        _last = null;
        _lastAt = null;
        _ambient.update(conditions: const AmbientConditions());
        return;
      }
      final result = await _repository.current(
        weather: settings.showWeather,
        place: settings.showPlace,
      );
      final report = result.getRight().toNullable();
      if (report == null) {
        AppLogger.warning(
          'Weather refresh failed: ${result.getLeft().toNullable()?.messageKey}',
        );
        return;
      }
      _last = report;
      _lastAt = DateTime.now();
      final conditions = report.conditions;
      _ambient.update(
        conditions: AmbientConditions(
          temperatureC: conditions?.temperatureC,
          description: conditions?.description,
          aqi: conditions?.aqi,
          place: report.place,
        ),
      );
      await _send(report: report, settings: settings);
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _send({
    required WeatherReport report,
    required VehicleDisplaySettings settings,
  }) async {
    final model = _link.currentModel;
    if (!model.capabilities.location ||
        !_link.currentStatus.isConnected ||
        _calls.onScreen) {
      return;
    }
    final frames = <List<int>>[];
    final conditions = report.conditions;
    var switched = false;
    if (model.capabilities.weather &&
        settings.showWeather &&
        conditions != null &&
        !_navigation.active) {
      if (model.family != VehicleFamily.n360) {
        frames.add(WeatherFrames.screen(screen: VehicleScreen.weather));
        switched = true;
      }
      frames.add(
        WeatherFrames.weather(
          model: model,
          kind: conditions.kind,
          aqi: conditions.aqi ?? 0,
          rainPercent: conditions.rainPercent,
          description: conditions.description,
        ),
      );
    }
    final place = report.place;
    if (settings.showPlace && place != null && place.trim().isNotEmpty) {
      frames.add(WeatherFrames.location(place: place));
    }
    if (frames.isEmpty) {
      return;
    }
    try {
      await _link.sendAll(frames: frames);
      if (switched &&
          _status != null &&
          _link.currentStatus.isConnected &&
          !_navigation.active) {
        _weatherScreenOn = true;
      }
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Weather frames not sent',
        error: error,
        stackTrace: stack,
      );
    }
  }

  void _onStatus(VehicleLinkStatus status) {
    if (status.isConnected) {
      return;
    }
    _timer?.cancel();
    _timer = null;
    _weatherScreenOn = false;
  }

  void _onNavigation(bool active) {
    if (active) {
      if (!_weatherScreenOn) {
        return;
      }
      _weatherScreenOn = false;
      unawaited(_restoreHome());
      return;
    }
    final last = _last;
    final lastAt = _lastAt;
    if (_status != null &&
        last != null &&
        lastAt != null &&
        DateTime.now().difference(lastAt) < _interval * 2) {
      unawaited(_send(report: last, settings: _readSettings()));
    }
  }

  Future<void> _restoreHome() async {
    try {
      await _link.send(frame: WeatherFrames.screen(screen: VehicleScreen.home));
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Home screen switch failed',
        error: error,
        stackTrace: stack,
      );
    }
  }

  VehicleDisplaySettings _readSettings() {
    try {
      return _settings.read();
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Display settings unreadable',
        error: error,
        stackTrace: stack,
      );
      return const VehicleDisplaySettings();
    }
  }
}
