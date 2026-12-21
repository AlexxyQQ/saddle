import 'package:injectable/injectable.dart';
import 'package:rxdart/rxdart.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/error/guard.dart';
import '../../../../core/error/guard_stream.dart';
import '../../../../core/error/typedef.dart';
import '../../../../core/generic/domain/entities/page.dart';
import '../../../../core/services/vehicle/domain/garage_store.dart';
import '../../domain/entities/ride_detail.dart';
import '../../domain/entities/ride_record.dart';
import '../../domain/helpers/ride_math.dart';
import '../../domain/helpers/ride_zone.dart';
import '../../domain/helpers/sample_rides.dart';
import '../../domain/params/ride_filter.dart';
import '../../domain/params/save_ride_params.dart';
import '../../domain/repositories/ride_repository.dart';
import '../data_sources/local/ride_local_data_source.dart';
import '../data_sources/local/ride_settings_data_source.dart';
import '../data_sources/remote/ride_export_data_source.dart';
import '../helpers/ride_csv.dart';

@LazySingleton(as: IRideRepository)
class RideRepositoryImpl implements IRideRepository {
  RideRepositoryImpl({
    required IRideLocalDataSource local,
    required IRideSettingsDataSource settings,
    required IRideExportDataSource exporter,
    required IGarageStore garage,
    @ignoreParam DateTime Function() clock = DateTime.now,
    @ignoreParam RideZone zone = RideZone.local,
  }) : _local = local,
       _settings = settings,
       _exporter = exporter,
       _garage = garage,
       _clock = clock,
       _zone = zone;

  static const String exportFileName = 'saddle-rides.csv';

  final IRideLocalDataSource _local;
  final IRideSettingsDataSource _settings;
  final IRideExportDataSource _exporter;
  final IGarageStore _garage;
  final DateTime Function() _clock;
  final RideZone _zone;

  String? get _bike => _garage.current.selectedAddress;

  @override
  Stream<List<RideRecord>> watchRides() => guardStream(
    _garage.changes
        .startWith(_garage.current)
        .map((garage) => garage.selectedAddress)
        .distinct()
        .switchMap((bike) => _local.watchRides(bike: bike)),
  );

  @override
  ResultFuture<PageResult<RideRecord>> page({
    required PageRequest page,
    required RideFilter filter,
  }) => guard(() async {
    final rides = await _local.page(
      filter: filter.copyWith(bike: filter.bike ?? _bike),
      offset: page.offset,
      limit: page.limit,
      today: _zone.today(now: _clock()),
      zone: _zone,
    );
    return PageResult.fromItems(rides, request: page);
  });

  @override
  ResultFuture<RideDetail> detail({required int id}) => guard(() async {
    final record = await _local.ride(id: id);
    if (record == null) {
      throw const CacheMissException();
    }
    final (samples, turns, route, stops) = await (
      _local.samples(ride: id),
      _local.turns(ride: id),
      _local.route(ride: id),
      _local.stops(ride: id),
    ).wait;
    return RideDetail(
      record: record,
      samples: samples,
      turns: turns,
      route: route,
      stops: stops,
    );
  });

  @override
  ResultFuture<void> rename({required int id, required String? name}) =>
      guard(() => _local.rename(id: id, name: name));

  @override
  ResultFuture<void> setStarred({required int id, required bool starred}) =>
      guard(() => _local.setStarred(id: id, starred: starred));

  @override
  ResultFuture<void> delete({required int id}) =>
      guard(() => _local.delete(id: id));

  @override
  ResultFuture<void> addSamples() => guard(() async {
    final bike = _bike;
    final rides = SampleRides.generate(
      today: _zone.today(now: _clock()),
      zone: _zone,
    );
    for (final samples in rides) {
      final summary = RideMath.summarize(samples: samples, zone: _zone);
      if (summary == null) {
        continue;
      }
      await _local.save(
        params: SaveRideParams(
          summary: summary,
          samples: samples,
          demo: true,
          turns: SampleRides.turnsFor(samples: samples),
          bike: bike,
        ),
      );
    }
  });

  @override
  ResultFuture<void> deleteSamples() => guard(_local.deleteDemo);

  @override
  ResultFuture<bool> export() => guard(() async {
    final rides = await _local.rides(bike: _bike);
    if (rides.isEmpty) {
      return false;
    }
    await _exporter.share(
      csv: RideCsv.build(oldestFirst: rides.reversed.toList(), zone: _zone),
      fileName: exportFileName,
    );
    return true;
  });

  @override
  ResultFuture<bool> recordRides() =>
      guard(() async => _settings.recordRides());

  @override
  ResultFuture<void> setRecordRides({required bool enabled}) =>
      guard(() => _settings.setRecordRides(enabled: enabled));
}
