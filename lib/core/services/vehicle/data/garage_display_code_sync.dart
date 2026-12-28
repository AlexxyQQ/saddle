import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../logger/data/app_logger.dart';
import '../domain/entities/vehicle_telemetry.dart';
import '../domain/garage_display_sync.dart';
import '../domain/garage_store.dart';
import '../domain/vehicle_link.dart';

@LazySingleton(as: IGarageDisplaySync)
class GarageDisplayCodeSync implements IGarageDisplaySync {
  GarageDisplayCodeSync({
    required IVehicleLink link,
    required IGarageStore garage,
  }) : _link = link,
       _garage = garage;

  final IVehicleLink _link;
  final IGarageStore _garage;
  StreamSubscription<VehicleTelemetry>? _telemetry;
  String? _savingAddress;
  int? _savingCode;

  @override
  void start() {
    _telemetry ??= _link.telemetry.listen(
      (telemetry) => unawaited(_onTelemetry(telemetry: telemetry)),
    );
  }

  @override
  Future<void> stop() async {
    final telemetry = _telemetry?.cancel();
    _telemetry = null;
    await telemetry;
  }

  Future<void> _onTelemetry({required VehicleTelemetry telemetry}) async {
    final code = telemetry.vehicleModelCode;
    final address = _link.currentAddress;
    if (code == null || address == null) {
      return;
    }
    final bike = _garage.current.bikes
        .where((bike) => bike.address == address)
        .firstOrNull;
    if (bike == null ||
        bike.displayCode == code ||
        (_savingAddress == address && _savingCode == code)) {
      return;
    }
    _savingAddress = address;
    _savingCode = code;
    try {
      await _garage.setDisplayCode(address: address, code: code);
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Display code was not saved',
        error: error,
        stackTrace: stack,
      );
    } finally {
      if (_savingAddress == address && _savingCode == code) {
        _savingAddress = null;
        _savingCode = null;
      }
    }
  }
}
