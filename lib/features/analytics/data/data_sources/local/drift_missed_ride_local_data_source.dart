import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/error/app_exception.dart';
import '../../../../../core/storage/database/app_database.dart';
import '../../../domain/entities/missed_ride.dart';
import '../../../domain/entities/odometer_mark.dart';
import '../../helpers/missed_ride_rows.dart';
import 'missed_ride_local_data_source.dart';

@LazySingleton(as: IMissedRideLocalDataSource)
class DriftMissedRideLocalDataSource implements IMissedRideLocalDataSource {
  const DriftMissedRideLocalDataSource({required AppDatabase database})
    : _db = database;

  final AppDatabase _db;

  @override
  Stream<List<MissedRide>> watch({required String bike}) =>
      (_db.select(_db.missedRidesTable)
            ..where((r) => r.bike.equals(bike))
            ..orderBy([
              (r) => OrderingTerm.desc(r.toT),
              (r) => OrderingTerm.desc(r.id),
            ]))
          .watch()
          .map(
            (rows) => [
              for (final row in rows) MissedRideRows.missedRide(row: row),
            ],
          )
          .handleError(
            (Object error) => throw StorageException(cause: error),
            test: (error) => error is! AppException,
          );

  @override
  Future<OdometerMark?> mark({required String bike}) => _run(() async {
    final row = await (_db.select(
      _db.odometerMarksTable,
    )..where((r) => r.bike.equals(bike))).getSingleOrNull();
    return row == null ? null : MissedRideRows.mark(row: row);
  });

  @override
  Future<void> saveMark({required OdometerMark mark}) => _run(
    () => _db
        .into(_db.odometerMarksTable)
        .insertOnConflictUpdate(MissedRideRows.markRow(mark: mark)),
  );

  @override
  Future<void> recordGap({
    required OdometerMark from,
    required OdometerMark to,
  }) => _run(
    () => _db.transaction(() async {
      await _db
          .into(_db.missedRidesTable)
          .insert(MissedRideRows.gapRow(from: from, to: to));
      await _db
          .into(_db.odometerMarksTable)
          .insertOnConflictUpdate(MissedRideRows.markRow(mark: to));
    }),
  );

  @override
  Future<void> markPrompted({required int id}) => _run(
    () => (_db.update(_db.missedRidesTable)..where((r) => r.id.equals(id)))
        .write(const MissedRidesTableCompanion(prompted: Value(true))),
  );

  @override
  Future<void> record({required int id}) => _run(
    () => _db.transaction(() async {
      final row = await (_db.select(
        _db.missedRidesTable,
      )..where((r) => r.id.equals(id))).getSingleOrNull();
      if (row == null) {
        return;
      }
      await _db
          .into(_db.ridesTable)
          .insert(
            MissedRideRows.ride(ride: MissedRideRows.missedRide(row: row)),
          );
      await (_db.delete(
        _db.missedRidesTable,
      )..where((r) => r.id.equals(id))).go();
    }),
  );

  @override
  Future<void> dismiss({required int id}) => _run(
    () =>
        (_db.delete(_db.missedRidesTable)..where((r) => r.id.equals(id))).go(),
  );

  Future<T> _run<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on Object catch (error) {
      throw StorageException(cause: error);
    }
  }
}
