import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:rxdart/rxdart.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/error/guard.dart';
import '../../../../core/error/typedef.dart';
import '../../../../core/services/logger/data/app_logger.dart';
import '../../../../core/services/vehicle/domain/entities/garage.dart';
import '../../../../core/services/vehicle/domain/entities/paired_vehicle.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_profile.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_link_status.dart';
import '../../../../core/services/vehicle/domain/garage_store.dart';
import '../../../../core/services/vehicle/domain/paired_vehicle_store.dart';
import '../../../../core/services/vehicle/domain/vehicle_link.dart';
import '../../domain/entities/telemetry_snapshot.dart';
import '../../domain/repositories/vehicle_session_repository.dart';
import '../data_sources/local/dashboard_local_data_source.dart';
import '../models/vehicle_telemetry_model.dart';

@LazySingleton(as: IVehicleSessionRepository)
class VehicleSessionRepositoryImpl implements IVehicleSessionRepository {
  VehicleSessionRepositoryImpl({
    required IVehicleLink link,
    required IPairedVehicleStore pairedStore,
    required IGarageStore garage,
    required IDashboardLocalDataSource local,
    @ignoreParam DateTime Function() clock = DateTime.now,
    @ignoreParam Duration writeEvery = defaultWriteEvery,
  }) : _link = link,
       _pairedStore = pairedStore,
       _garageStore = garage,
       _local = local,
       _clock = clock,
       _writeEvery = writeEvery,
       _known = garage.current.addresses {
    _subscription = _link.telemetry.listen(
      _enqueue,
      onError: (Object error, StackTrace stack) => AppLogger.warning(
        'Telemetry stream failed',
        error: error,
        stackTrace: stack,
      ),
    );
    _garage = garage.changes.listen(
      _onGarage,
      onError: (Object error, StackTrace stack) => AppLogger.warning(
        'Garage stream failed',
        error: error,
        stackTrace: stack,
      ),
    );
  }

  static const Duration defaultWriteEvery = Duration(seconds: 5);

  final IVehicleLink _link;
  final IPairedVehicleStore _pairedStore;
  final IGarageStore _garageStore;
  final IDashboardLocalDataSource _local;
  final DateTime Function() _clock;
  final Duration _writeEvery;
  late final StreamSubscription<VehicleTelemetry> _subscription;
  late final StreamSubscription<Garage> _garage;
  Set<String> _known;
  Future<void> _pending = Future<void>.value();
  Timer? _flush;
  String? _address;
  VehicleTelemetryModel? _latest;
  VehicleTelemetryModel? _written;
  DateTime? _writtenAt;

  void _enqueue(VehicleTelemetry event) {
    if (VehicleTelemetryModel.fromEntity(telemetry: event).isEmpty) {
      return;
    }
    _serial(
      what: 'Telemetry snapshot update failed',
      body: () => _record(event: event),
    );
  }

  void _onGarage(Garage garage) {
    final current = garage.addresses;
    final removed = _known.difference(current);
    _known = current;
    for (final address in removed) {
      _serial(
        what: 'Telemetry snapshot clear failed',
        body: () => _forget(address: address),
      );
    }
  }

  void _serial({required String what, required Future<void> Function() body}) {
    _pending = _pending.then((_) async {
      final result = await guard(body);
      result.match(
        (failure) => AppLogger.warning(what, error: failure),
        (_) {},
      );
    });
  }

  Future<void> _record({required VehicleTelemetry event}) async {
    final address = _pairedStore.read()?.address;
    if (address == null) {
      return;
    }
    if (address != _address) {
      await _write();
      _address = address;
      _latest = _local.readTelemetry(address: address);
      _written = _latest;
      _writtenAt = null;
    }
    final merged = (_latest?.toEntity() ?? const VehicleTelemetry()).merge(
      next: event,
    );
    _latest = VehicleTelemetryModel.fromEntity(
      telemetry: merged,
      savedAt: _clock(),
    );
    final last = _writtenAt;
    final wait = last == null
        ? Duration.zero
        : _writeEvery - _clock().difference(last);
    if (wait <= Duration.zero) {
      await _write();
    } else {
      _flush ??= Timer(wait, () {
        _flush = null;
        _serial(what: 'Telemetry snapshot write failed', body: _write);
      });
    }
  }

  Future<void> _write() async {
    _flush?.cancel();
    _flush = null;
    final address = _address;
    final model = _latest;
    if (address == null || model == null || model == _written) {
      return;
    }
    _writtenAt = _clock();
    await _local.saveTelemetry(address: address, model: model);
    _written = model;
  }

  Future<void> _forget({required String address}) async {
    if (address == _address) {
      _flush?.cancel();
      _flush = null;
      _address = null;
      _latest = null;
      _written = null;
      _writtenAt = null;
    }
    await _local.clearTelemetry(address: address);
  }

  @override
  @disposeMethod
  Future<void> dispose() async {
    await _subscription.cancel();
    await _garage.cancel();
    _serial(what: 'Telemetry snapshot write failed', body: _write);
    await _pending;
  }

  @override
  Stream<VehicleLinkStatus> watchStatus() =>
      Rx.defer(() => _link.status.startWith(_link.currentStatus)).distinct();

  @override
  Stream<VehicleTelemetry> watchTelemetry() => _link.telemetry;

  @override
  Stream<VehicleProfile> watchProfile() =>
      Rx.defer(() => _garageStore.changes.startWith(_garageStore.current))
          .map((garage) => garage.selected?.profile ?? const VehicleProfile())
          .distinct();

  @override
  ResultFuture<PairedVehicle?> pairedVehicle() =>
      guard(() async => _pairedStore.read());

  @override
  ResultFuture<TelemetrySnapshot?> lastTelemetry() => guard(() async {
    await _pending;
    final address = _pairedStore.read()?.address;
    if (address == null) {
      return null;
    }
    final model = address == _address
        ? _latest
        : _local.readTelemetry(address: address);
    return model?.toSnapshot();
  });

  @override
  ResultFuture<void> connect() => guard(() async {
    final vehicle = _pairedStore.read();
    if (vehicle == null) {
      throw const BluetoothException(
        reason: BluetoothFailureReason.deviceNotFound,
      );
    }
    await _link.connect(vehicle: vehicle);
  });

  @override
  ResultFuture<void> disconnect() => guard(_link.disconnect);
}
