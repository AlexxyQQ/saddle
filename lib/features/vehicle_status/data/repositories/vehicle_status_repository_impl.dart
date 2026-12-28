import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:rxdart/rxdart.dart';

import '../../../../core/error/guard.dart';
import '../../../../core/error/guard_stream.dart';
import '../../../../core/error/typedef.dart';
import '../../../../core/services/logger/data/app_logger.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_link_status.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_model.dart';
import '../../../../core/services/vehicle/domain/garage_store.dart';
import '../../../../core/services/vehicle/domain/vehicle_link.dart';
import '../../domain/entities/track_records.dart';
import '../../domain/entities/vehicle_status.dart';
import '../../domain/helpers/status_session.dart';
import '../../domain/repositories/vehicle_status_repository.dart';
import '../data_sources/local/track_records_data_source.dart';

@LazySingleton(as: IVehicleStatusRepository)
class VehicleStatusRepositoryImpl implements IVehicleStatusRepository {
  VehicleStatusRepositoryImpl({
    required IGarageStore garage,
    required IVehicleLink link,
    required ITrackRecordsDataSource records,
    @ignoreParam Duration throttle = defaultThrottle,
  }) : _garage = garage,
       _link = link,
       _records = records,
       _throttle = throttle;

  static const Duration defaultThrottle = Duration(milliseconds: 250);

  final IGarageStore _garage;
  final IVehicleLink _link;
  final ITrackRecordsDataSource _records;
  final Duration _throttle;
  final PublishSubject<void> _resets = PublishSubject<void>();

  VehicleModel get _model =>
      _garage.current.selected?.model ?? _link.currentModel;

  @override
  Stream<VehicleStatus> watch() => guardStream(
    _garage.changes
        .startWith(_garage.current)
        .map((garage) => garage.selectedAddress)
        .distinct()
        .switchMap(_watchBike),
  );

  @override
  ResultFuture<void> resetSession() => guard(() async {
    if (!_resets.isClosed) {
      _resets.add(null);
    }
  });

  @override
  @disposeMethod
  Future<void> dispose() => _resets.close();

  Stream<VehicleStatus> _watchBike(String? address) {
    final session = StatusSession(
      records: address == null
          ? const TrackRecords()
          : _records.read(address: address),
    )..observe(telemetry: _link.currentTelemetry, model: _model);
    var previous = _link.currentStatus;
    return Rx.merge<void>([
          _link.status.map((status) {
            if (previous == VehicleLinkStatus.disconnected &&
                status != VehicleLinkStatus.disconnected) {
              session.reset();
            }
            previous = status;
          }),
          _link.telemetry.map(
            (telemetry) => session.observe(telemetry: telemetry, model: _model),
          ),
          _link.models.map((_) {}),
          _garage.changes.map((_) {}),
          _resets.map((_) => session.reset()),
        ])
        .startWith(null)
        .asyncMap((_) => _snapshot(address: address, session: session))
        .distinct()
        .throttleTime(_throttle, leading: true, trailing: true);
  }

  Future<VehicleStatus> _snapshot({
    required String? address,
    required StatusSession session,
  }) async {
    if (address != null && session.takeRecordsChange()) {
      final saved = await guard(
        () => _records.write(address: address, records: session.records),
      );
      saved.fold(
        (failure) => AppLogger.warning(
          'Track records not saved',
          error: failure.messageKey,
        ),
        (_) {},
      );
    }
    return VehicleStatus(
      model: _model,
      link: _link.currentStatus,
      telemetry: _link.currentTelemetry,
      laps: session.laps,
      records: session.records,
      maxLeanAngle: session.maxLeanAngle,
    );
  }
}
