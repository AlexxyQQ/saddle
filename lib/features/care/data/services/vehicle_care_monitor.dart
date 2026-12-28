import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../core/services/logger/data/app_logger.dart';
import '../../../../core/services/vehicle/data/helpers/text_frames.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_profile.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_link_status.dart';
import '../../../../core/services/vehicle/domain/garage_store.dart';
import '../../../../core/services/vehicle/domain/navigation_activity.dart';
import '../../../../core/services/vehicle/domain/range_estimator.dart';
import '../../../../core/services/vehicle/domain/vehicle_link.dart';
import '../../domain/entities/bike_reading.dart';
import '../../domain/entities/care_alert.dart';
import '../../domain/entities/care_status.dart';
import '../../domain/helpers/care_intervals.dart';
import '../../domain/helpers/care_math.dart';
import '../../domain/helpers/low_fuel_watch.dart';
import '../../domain/helpers/refuel_detector.dart';
import '../../domain/params/add_fill_params.dart';
import '../../domain/services/care_monitor.dart';
import '../data_sources/local/care_local_data_source.dart';
import '../data_sources/local/care_settings_data_source.dart';
import '../helpers/care_rows.dart';
import 'care_fuel_anchor_sync.dart';

@LazySingleton(as: ICareMonitor)
class VehicleCareMonitor implements ICareMonitor {
  VehicleCareMonitor({
    required IVehicleLink link,
    required ICareLocalDataSource local,
    required ICareSettingsDataSource settings,
    required IGarageStore garage,
    required INavigationActivity navigation,
    required CareFuelAnchorSync anchors,
    @ignoreParam DateTime Function() clock = DateTime.now,
    @ignoreParam Duration flash = defaultFlash,
  }) : _link = link,
       _local = local,
       _settings = settings,
       _garage = garage,
       _navigation = navigation,
       _anchors = anchors,
       _clock = clock,
       _flash = flash;

  static const Duration defaultFlash = Duration(seconds: 10);
  static const Duration holdMargin = Duration(seconds: 2);

  final IVehicleLink _link;
  final ICareLocalDataSource _local;
  final ICareSettingsDataSource _settings;
  final IGarageStore _garage;
  final INavigationActivity _navigation;
  final CareFuelAnchorSync _anchors;
  final DateTime Function() _clock;
  final Duration _flash;
  final _alerts = StreamController<CareAlert>.broadcast();

  StreamSubscription<VehicleTelemetry>? _telemetry;
  StreamSubscription<VehicleLinkStatus>? _status;
  Timer? _restore;
  String? _bike;
  RefuelDetector? _refuel;
  LowFuelWatch? _lowFuel;
  BikeReading? _saved;
  bool _dueChecked = false;
  VehicleTelemetry? _next;
  bool _busy = false;
  Future<void> _draining = Future<void>.value();

  @override
  Stream<CareAlert> get alerts => _alerts.stream;

  @override
  void start() {
    if (_telemetry != null) {
      return;
    }
    _status = _link.status.listen((status) {
      if (!status.isConnected) {
        _endSession();
      }
    });
    _telemetry = _link.telemetry.listen(_queue);
  }

  void _queue(VehicleTelemetry telemetry) {
    _next = telemetry;
    if (_busy) {
      return;
    }
    _busy = true;
    _draining = _drain();
  }

  Future<void> _drain() async {
    try {
      for (var telemetry = _next; telemetry != null; telemetry = _next) {
        _next = null;
        await _guarded(telemetry: telemetry);
      }
    } finally {
      _busy = false;
    }
  }

  @override
  Future<void> stop() async {
    final telemetry = _telemetry?.cancel();
    final status = _status?.cancel();
    _telemetry = null;
    _status = null;
    _next = null;
    _endSession();
    await telemetry;
    await status;
    await _draining;
    _restore?.cancel();
    _restore = null;
  }

  @override
  @disposeMethod
  Future<void> dispose() async {
    await stop();
    await _alerts.close();
  }

  void _endSession() {
    _bike = null;
    _refuel = null;
    _lowFuel = null;
    _saved = null;
    _dueChecked = false;
  }

  Future<void> _guarded({required VehicleTelemetry telemetry}) async {
    try {
      await _onTelemetry(telemetry: telemetry);
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Care monitor update failed',
        error: error,
        stackTrace: stack,
      );
    }
  }

  Future<void> _onTelemetry({required VehicleTelemetry telemetry}) async {
    if (!_link.currentStatus.isConnected) {
      _endSession();
      return;
    }
    final bike = _garage.current.selectedAddress;
    if (bike == null) {
      return;
    }
    final settings = _settings.read();
    if (_bike != bike) {
      _endSession();
      final reading = await _local.reading(bike: bike);
      if (!_link.currentStatus.isConnected ||
          _telemetry == null ||
          _garage.current.selectedAddress != bike) {
        _endSession();
        return;
      }
      _bike = bike;
      _refuel = RefuelDetector(level: reading?.fuelBars);
      _lowFuel = LowFuelWatch(limitKm: settings.clampedLowFuelKm);
    }
    final refuel = _refuel!;
    final lowFuel = _lowFuel!;
    final now = _clock().millisecondsSinceEpoch;
    final model = _link.currentModel;
    final fuel = model.capabilities.fuel;
    final bars = fuel ? telemetry.fuelGauge(model: model) : null;
    final odo = telemetry.odometerTenths;

    final before = refuel.baseline;
    if (refuel.feed(
          bars: bars,
          standing: (telemetry.speedKmh ?? 0) == 0,
          now: now,
        ) &&
        settings.refuelDetect &&
        odo != null &&
        before != null) {
      await _anchors.around(
        bike: bike,
        change: () => _local.addFill(
          bike: bike,
          params: AddFillParams(
            odometerTenths: odo,
            full: bars == model.fuelGaugeBars,
            auto: true,
          ),
          t: now,
        ),
      );
      _alerts.add(
        CareAlert.refuel(
          odometerKm: odo / 10,
          fromBars: before,
          toBars: bars ?? 0,
        ),
      );
    }
    final range = bars == 0
        ? null
        : RangeEstimator.estimate(
            telemetry: telemetry,
            model: model,
            profile:
                _garage.current.selected?.profile ?? const VehicleProfile(),
          )?.km;
    if (settings.lowFuelAlert &&
        fuel &&
        lowFuel.feed(rangeKm: range, bars: bars, now: now)) {
      _alerts.add(
        CareAlert.lowFuel(
          rangeKm: range != null && range > 0 ? range : null,
          bars: bars,
        ),
      );
    }
    final reading = BikeReading(
      odometerTenths: odo,
      fuelBars: refuel.baseline,
      t: now,
    );
    final last = _saved;
    if (last == null ||
        last.fuelBars != reading.fuelBars ||
        (odo != null && (last.odometerTenths ?? 0) ~/ 10 != odo ~/ 10)) {
      await _local.saveReading(bike: bike, reading: reading);
      _saved = reading;
    }
    if (!_dueChecked && odo != null) {
      _dueChecked = true;
      await _checkDue(bike: bike, odometerTenths: odo, ev: !fuel);
    }
  }

  Future<void> _checkDue({
    required String bike,
    required int odometerTenths,
    required bool ev,
  }) async {
    if (!_settings.read().reminders) {
      return;
    }
    final today = _clock();
    final profile = _garage.current.selected?.profile ?? const VehicleProfile();
    final due = CareMath.due(
      records: CareIntervals.effectiveAll(
        records: await _local.records(bike: bike),
        profile: profile,
        specs: (_garage.current.selected?.model ?? _link.currentModel).specs,
      ),
      odometerTenths: odometerTenths,
      today: today,
      ev: ev,
    );
    if (due.isEmpty) {
      return;
    }
    await _flashText(status: due.first);
    final day = CareRows.dueText(due: today)!;
    if (_settings.notifiedOn() == day) {
      return;
    }
    await _settings.setNotifiedOn(day: day);
    _alerts.add(CareAlert.due(items: due));
  }

  Future<void> _flashText({required CareStatus status}) async {
    if (_navigation.active) {
      return;
    }
    try {
      await _link.sendHeldText(
        frame: TextFrames.lineOne(
          value: status.displayText,
          model: _link.currentModel,
        ),
        hold: _flash + holdMargin,
      );
    } on Object catch (error, stack) {
      AppLogger.warning('Care text not sent', error: error, stackTrace: stack);
      return;
    }
    if (_telemetry == null || !_link.currentStatus.isConnected) {
      return;
    }
    _restore?.cancel();
    _restore = Timer(_flash, () => unawaited(_restoreText()));
  }

  Future<void> _restoreText() async {
    _restore = null;
    if (!_link.currentStatus.isConnected || _navigation.active) {
      return;
    }
    try {
      await _link.sendDisplayText();
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Display text restore failed',
        error: error,
        stackTrace: stack,
      );
    }
  }
}
