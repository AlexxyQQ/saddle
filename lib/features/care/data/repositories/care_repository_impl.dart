import 'package:injectable/injectable.dart';
import 'package:rxdart/rxdart.dart';

import '../../../../core/error/guard.dart';
import '../../../../core/error/guard_stream.dart';
import '../../../../core/error/typedef.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_profile.dart';
import '../../../../core/services/vehicle/domain/garage_store.dart';
import '../../../../core/services/vehicle/domain/vehicle_link.dart';
import '../../domain/entities/care_record.dart';
import '../../domain/entities/care_settings.dart';
import '../../domain/entities/care_snapshot.dart';
import '../../domain/entities/fill.dart';
import '../../domain/helpers/care_intervals.dart';
import '../../domain/helpers/care_math.dart';
import '../../domain/params/add_fill_params.dart';
import '../../domain/params/record_service_params.dart';
import '../../domain/repositories/care_repository.dart';
import '../data_sources/local/care_local_data_source.dart';
import '../data_sources/local/care_settings_data_source.dart';
import '../services/care_fuel_anchor_sync.dart';

@LazySingleton(as: ICareRepository)
class CareRepositoryImpl implements ICareRepository {
  CareRepositoryImpl({
    required ICareLocalDataSource local,
    required ICareSettingsDataSource settings,
    required IGarageStore garage,
    required IVehicleLink link,
    required CareFuelAnchorSync anchors,
    @ignoreParam DateTime Function() clock = DateTime.now,
  }) : _local = local,
       _settings = settings,
       _garage = garage,
       _link = link,
       _anchors = anchors,
       _clock = clock;

  final ICareLocalDataSource _local;
  final ICareSettingsDataSource _settings;
  final IGarageStore _garage;
  final IVehicleLink _link;
  final CareFuelAnchorSync _anchors;
  final DateTime Function() _clock;

  String? get _bike => _garage.current.selectedAddress;

  @override
  Stream<CareSnapshot> watch() => guardStream(
    _garage.changes
        .startWith(_garage.current)
        .map((garage) => garage.selectedAddress)
        .distinct()
        .switchMap(_watchBike),
  );

  Stream<CareSnapshot> _watchBike(String? bike) => Rx.combineLatest5(
    _local.watchFills(bike: bike),
    _local.watchRecords(bike: bike),
    _local.watchReading(bike: bike),
    _link.telemetry
        .map((telemetry) => telemetry.odometerTenths)
        .startWith(_link.currentTelemetry.odometerTenths)
        .distinct(),
    _garage.changes
        .startWith(_garage.current)
        .map((garage) => garage.selected)
        .distinct(),
    (fills, records, reading, odometer, selected) {
      final profile = selected?.profile ?? const VehicleProfile();
      final model = selected?.model ?? _link.currentModel;
      return CareSnapshot(
        fills: fills,
        records: CareIntervals.effectiveAll(
          records: records,
          profile: profile,
          specs: model.specs,
        ),
        reading: reading,
        liveOdometerTenths: _link.currentStatus.isConnected ? odometer : null,
        ev: !_link.currentModel.capabilities.fuel,
        profile: profile,
        model: model,
      );
    },
  );

  @override
  ResultFuture<void> addFill({required AddFillParams params}) => guard(
    () => _changeFills(
      change: () => _local.addFill(
        bike: _bike,
        params: params,
        t: _clock().millisecondsSinceEpoch,
      ),
    ),
  );

  @override
  ResultFuture<void> updateFill({required Fill fill}) =>
      guard(() => _changeFills(change: () => _local.updateFill(fill: fill)));

  @override
  ResultFuture<void> deleteFill({required int id}) =>
      guard(() => _changeFills(change: () => _local.deleteFill(id: id)));

  Future<void> _changeFills({required Future<void> Function() change}) async {
    Future<void> apply() async {
      await change();
      await _syncLearned();
    }

    final bike = _bike;
    await (bike == null ? apply() : _anchors.around(bike: bike, change: apply));
  }

  Future<void> _syncLearned() async {
    final bike = _bike;
    if (bike == null) {
      return;
    }
    final fills = await _local.watchFills(bike: bike).first;
    final learned = CareMath.learnedKmpl(spans: CareMath.spans(fills: fills));
    final stored = _garage.current.selected?.profile.learnedKmpl;
    if (learned != stored) {
      await _garage.setLearnedKmpl(address: bike, kmpl: learned);
    }
  }

  @override
  ResultFuture<void> saveRecord({required CareRecord record}) =>
      guard(() => _local.saveRecord(bike: _bike, record: record));

  @override
  ResultFuture<void> recordService({required RecordServiceParams params}) =>
      guard(() async {
        final bike = _garage.current.selected;
        if (bike != null) {
          await _garage.updateProfile(
            address: bike.address,
            profile: bike.profile.copyWith(
              lastServiceDate: DateTime(
                params.date.year,
                params.date.month,
                params.date.day,
              ),
              lastServiceOdometerKm: params.odometerTenths ~/ 10,
            ),
          );
        }
        final stored = await _local.records(bike: bike?.address);
        for (final item in params.items) {
          final record =
              stored.where((record) => record.item == item).firstOrNull ??
              CareRecord.initial(item: item);
          await _local.saveRecord(
            bike: bike?.address,
            record: record.copyWith(
              doneOdometerTenths: params.odometerTenths,
              everyKm: record.everyKm ?? item.defaultEveryKm,
            ),
          );
        }
      });

  @override
  ResultFuture<CareSettings> settings() => guard(() async => _settings.read());

  @override
  ResultFuture<void> saveSettings({required CareSettings settings}) =>
      guard(() => _settings.save(settings: settings));
}
