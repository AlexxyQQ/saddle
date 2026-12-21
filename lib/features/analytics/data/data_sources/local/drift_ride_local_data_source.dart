import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/error/app_exception.dart';
import '../../../../../core/storage/database/app_database.dart';
import '../../../domain/entities/ride_record.dart';
import '../../../domain/entities/ride_sample.dart';
import '../../../domain/entities/ride_stop.dart';
import '../../../domain/entities/ride_turn.dart';
import '../../../domain/entities/route_point.dart';
import '../../../domain/helpers/ride_zone.dart';
import '../../../domain/params/ride_filter.dart';
import '../../../domain/params/save_ride_params.dart';
import '../../helpers/ride_filter_sql.dart';
import '../../helpers/ride_rows.dart';
import 'ride_local_data_source.dart';

@LazySingleton(as: IRideLocalDataSource)
class DriftRideLocalDataSource implements IRideLocalDataSource {
  const DriftRideLocalDataSource({required AppDatabase database})
    : _db = database;

  final AppDatabase _db;

  @override
  Stream<List<RideRecord>> watchRides({required String? bike}) =>
      _ridesQuery(bike: bike)
          .watch()
          .map(_records)
          .handleError(
            (Object error) => throw StorageException(cause: error),
            test: (error) => error is! AppException,
          );

  @override
  Future<List<RideRecord>> rides({required String? bike}) =>
      _run(() async => _records(await _ridesQuery(bike: bike).get()));

  @override
  Future<List<RideRecord>> page({
    required RideFilter filter,
    required int offset,
    required int limit,
    required DateTime today,
    required RideZone zone,
  }) => _run(() async {
    final (where, args) = RideFilterSql.where(
      filter: filter,
      today: today,
      zone: zone,
    );
    final rows = await _db
        .customSelect(
          'SELECT * FROM rides${where == null ? '' : ' WHERE $where'} '
          'ORDER BY ${RideFilterSql.orderBy(sort: filter.sort)} '
          'LIMIT ? OFFSET ?',
          variables: [
            for (final arg in args)
              arg is int ? Variable.withInt(arg) : Variable.withString('$arg'),
            Variable.withInt(limit),
            Variable.withInt(offset),
          ],
          readsFrom: {_db.ridesTable},
        )
        .get();
    return [
      for (final row in rows)
        RideRows.record(row: _db.ridesTable.map(row.data)),
    ];
  });

  @override
  Future<RideRecord?> ride({required int id}) => _run(() async {
    final row = await (_db.select(
      _db.ridesTable,
    )..where((r) => r.id.equals(id))).getSingleOrNull();
    return row == null ? null : RideRows.record(row: row);
  });

  @override
  Future<List<RideSample>> samples({required int ride}) => _run(() async {
    final rows =
        await (_db.select(_db.samplesTable)
              ..where((r) => r.ride.equals(ride))
              ..orderBy([(r) => OrderingTerm.asc(r.t)]))
            .get();
    return [for (final row in rows) RideRows.sample(row: row)];
  });

  @override
  Future<List<RideTurn>> turns({required int ride}) => _run(() async {
    final rows =
        await (_db.select(_db.turnsTable)
              ..where((r) => r.ride.equals(ride))
              ..orderBy([(r) => OrderingTerm.asc(r.t)]))
            .get();
    return [for (final row in rows) RideRows.turn(row: row)];
  });

  @override
  Future<List<RoutePoint>> route({required int ride}) => _run(() async {
    final rows =
        await (_db.select(_db.routePointsTable)
              ..where((r) => r.ride.equals(ride))
              ..orderBy([(r) => OrderingTerm.asc(r.t)]))
            .get();
    return [for (final row in rows) RideRows.routePoint(row: row)];
  });

  @override
  Future<List<RideStop>> stops({required int ride}) => _run(() async {
    final rows =
        await (_db.select(_db.stopsTable)
              ..where((r) => r.ride.equals(ride))
              ..orderBy([(r) => OrderingTerm.asc(r.start)]))
            .get();
    return [for (final row in rows) RideRows.stop(row: row)];
  });

  @override
  Future<int> save({required SaveRideParams params}) => _run(
    () => _db.transaction(() async {
      final id = await _db
          .into(_db.ridesTable)
          .insert(RideRows.ride(params: params));
      await _db.batch((batch) {
        batch
          ..insertAll(_db.samplesTable, [
            for (final sample in params.samples)
              RideRows.sampleRow(ride: id, sample: sample),
          ])
          ..insertAll(_db.turnsTable, [
            for (final turn in params.turns)
              RideRows.turnRow(ride: id, turn: turn),
          ])
          ..insertAll(_db.routePointsTable, [
            for (final point in params.route)
              RideRows.routePointRow(ride: id, point: point),
          ])
          ..insertAll(_db.stopsTable, [
            for (final stop in params.stops)
              RideRows.stopRow(ride: id, stop: stop),
          ]);
      });
      return id;
    }),
  );

  @override
  Future<void> rename({required int id, required String? name}) => _run(
    () => (_db.update(_db.ridesTable)..where((r) => r.id.equals(id))).write(
      RidesTableCompanion(name: Value(name)),
    ),
  );

  @override
  Future<void> setStarred({required int id, required bool starred}) => _run(
    () => (_db.update(_db.ridesTable)..where((r) => r.id.equals(id))).write(
      RidesTableCompanion(starred: Value(starred)),
    ),
  );

  @override
  Future<void> delete({required int id}) => _run(
    () => _db.transaction(() async {
      await (_db.delete(_db.turnsTable)..where((r) => r.ride.equals(id))).go();
      await (_db.delete(
        _db.routePointsTable,
      )..where((r) => r.ride.equals(id))).go();
      await (_db.delete(_db.stopsTable)..where((r) => r.ride.equals(id))).go();
      await (_db.delete(
        _db.samplesTable,
      )..where((r) => r.ride.equals(id))).go();
      await (_db.delete(_db.ridesTable)..where((r) => r.id.equals(id))).go();
    }),
  );

  @override
  Future<void> deleteDemo() => _run(
    () => _db.transaction(() async {
      final demo = _db.selectOnly(_db.ridesTable)
        ..addColumns([_db.ridesTable.id])
        ..where(_db.ridesTable.demo.equals(true));
      await (_db.delete(
        _db.turnsTable,
      )..where((r) => r.ride.isInQuery(demo))).go();
      await (_db.delete(
        _db.samplesTable,
      )..where((r) => r.ride.isInQuery(demo))).go();
      await (_db.delete(
        _db.routePointsTable,
      )..where((r) => r.ride.isInQuery(demo))).go();
      await (_db.delete(
        _db.stopsTable,
      )..where((r) => r.ride.isInQuery(demo))).go();
      await (_db.delete(
        _db.ridesTable,
      )..where((r) => r.demo.equals(true))).go();
    }),
  );

  @override
  Future<void> adoptUnassigned({required String bike}) => _run(
    () => (_db.update(_db.ridesTable)..where((r) => r.bike.isNull())).write(
      RidesTableCompanion(bike: Value(bike)),
    ),
  );

  SimpleSelectStatement<$RidesTableTable, RideRow> _ridesQuery({
    required String? bike,
  }) => _db.select(_db.ridesTable)
    ..where(
      (r) => bike == null
          ? const Constant(true)
          : r.bike.equals(bike) | r.bike.isNull(),
    )
    ..orderBy([
      (r) => OrderingTerm.desc(r.start),
      (r) => OrderingTerm.desc(r.id),
    ]);

  List<RideRecord> _records(List<RideRow> rows) => [
    for (final row in rows) RideRows.record(row: row),
  ];

  Future<T> _run<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on Object catch (error) {
      throw StorageException(cause: error);
    }
  }
}
