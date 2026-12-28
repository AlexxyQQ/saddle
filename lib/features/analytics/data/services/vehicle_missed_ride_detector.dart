import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../core/generic/data/async_lock.dart';
import '../../../../core/services/logger/data/app_logger.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_link_status.dart';
import '../../../../core/services/vehicle/domain/garage_store.dart';
import '../../../../core/services/vehicle/domain/vehicle_link.dart';
import '../../domain/entities/odometer_mark.dart';
import '../../domain/services/missed_ride_detector.dart';
import '../data_sources/local/missed_ride_local_data_source.dart';
import '../data_sources/local/ride_settings_data_source.dart';

@LazySingleton(as: IMissedRideDetector)
class VehicleMissedRideDetector implements IMissedRideDetector {
  VehicleMissedRideDetector({
    required IVehicleLink link,
    required IMissedRideLocalDataSource local,
    required IRideSettingsDataSource settings,
    required IGarageStore garage,
    @ignoreParam DateTime Function() clock = DateTime.now,
    @ignoreParam Duration jumpHold = defaultJumpHold,
  }) : _link = link,
       _local = local,
       _settings = settings,
       _garage = garage,
       _clock = clock,
       _jumpHold = jumpHold;

  static const int minGapTenths = 10;
  static const Duration defaultJumpHold = Duration(seconds: 3);

  final IVehicleLink _link;
  final IMissedRideLocalDataSource _local;
  final IRideSettingsDataSource _settings;
  final IGarageStore _garage;
  final DateTime Function() _clock;
  final Duration _jumpHold;
  final _lock = AsyncLock();
  final Zone _callbackZone = Zone.current;

  StreamSubscription<VehicleTelemetry>? _telemetry;
  StreamSubscription<VehicleLinkStatus>? _status;
  OdometerMark? _mark;
  OdometerMark? _stored;
  int? _seenAt;
  OdometerMark? _jump;
  Timer? _jumpTimer;

  @override
  void start() {
    if (_telemetry != null) {
      return;
    }
    _status = _link.status.listen((status) {
      if (!status.isConnected) {
        unawaited(_serially(_flush));
      }
    });
    _telemetry = _link.telemetry.listen(_onTelemetry);
  }

  @override
  Future<void> stop() async {
    final telemetry = _telemetry?.cancel();
    final status = _status?.cancel();
    _telemetry = null;
    _status = null;
    await telemetry;
    await status;
    await _serially(_flush);
  }

  void _onTelemetry(VehicleTelemetry telemetry) {
    final seen = _read(telemetry: telemetry);
    if (seen != null) {
      unawaited(_serially(() => _observe(seen: seen)));
    }
  }

  OdometerMark? _read({required VehicleTelemetry telemetry}) {
    final odometer = telemetry.odometerTenths;
    final bike = _garage.current.selectedAddress;
    if (odometer == null ||
        odometer <= 0 ||
        bike == null ||
        !_link.currentStatus.isConnected ||
        _link.currentAddress != bike) {
      return null;
    }
    return OdometerMark(
      bike: bike,
      odometerTenths: odometer,
      t: _clock().millisecondsSinceEpoch,
    );
  }

  Future<void> _serially(Future<void> Function() body) =>
      _lock.synchronized(() async {
        try {
          await body();
        } on Object catch (error, stack) {
          AppLogger.warning(
            'Odometer mark update failed',
            error: error,
            stackTrace: stack,
          );
        }
      });

  Future<void> _observe({required OdometerMark seen}) async {
    var mark = _mark;
    if (mark == null || mark.bike != seen.bike) {
      await _flush();
      mark = await _local.mark(bike: seen.bike);
      if (mark == null) {
        await _save(mark: seen);
        _seenAt = seen.t;
        return;
      }
      _mark = _stored = mark;
    }
    final travelled = seen.odometerTenths - mark.odometerTenths;
    if (travelled < 0 || travelled >= minGapTenths) {
      _holdJump(seen: seen);
      return;
    }
    _clearJump();
    if (travelled > 0) {
      _mark = seen;
    }
    if (_mark!.wholeKm != _stored!.wholeKm) {
      await _save(mark: _mark!);
    }
    _seenAt = seen.t;
  }

  void _holdJump({required OdometerMark seen}) {
    final jump = _jump;
    if (jump != null && _follows(jump: jump, seen: seen)) {
      return;
    }
    _clearJump();
    _jump = seen;
    _jumpTimer = _callbackZone.run(
      () => Timer(_jumpHold, () => unawaited(_serially(_settleJump))),
    );
  }

  bool _follows({required OdometerMark jump, required OdometerMark seen}) {
    final travelled = seen.odometerTenths - jump.odometerTenths;
    return seen.bike == jump.bike && travelled >= 0 && travelled < minGapTenths;
  }

  Future<void> _settleJump() async {
    final jump = _jump;
    final mark = _mark;
    _clearJump();
    final seen = _read(telemetry: _link.currentTelemetry);
    if (jump == null ||
        mark == null ||
        seen == null ||
        !_follows(jump: jump, seen: seen)) {
      return;
    }
    if (jump.odometerTenths > mark.odometerTenths && _settings.recordRides()) {
      await _local.recordGap(from: mark, to: jump);
      _mark = _stored = jump;
    } else {
      await _save(mark: jump);
    }
    await _observe(seen: seen);
  }

  void _clearJump() {
    _jumpTimer?.cancel();
    _jumpTimer = null;
    _jump = null;
  }

  Future<void> _save({required OdometerMark mark}) async {
    await _local.saveMark(mark: mark);
    _mark = _stored = mark;
  }

  Future<void> _flush() async {
    _clearJump();
    final mark = _mark;
    final seenAt = _seenAt;
    if (mark == null || seenAt == null) {
      return;
    }
    final last = mark.copyWith(t: seenAt);
    if (last != _stored) {
      await _save(mark: last);
    }
    _mark = null;
    _stored = null;
    _seenAt = null;
  }
}
