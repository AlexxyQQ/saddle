import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/error/app_exception.dart';
import '../../../../../core/storage/database/app_database.dart';
import '../../../domain/entities/bike_reading.dart';
import '../../../domain/entities/care_record.dart';
import '../../../domain/entities/fill.dart';
import '../../../domain/params/add_fill_params.dart';
import '../../helpers/care_rows.dart';
import 'care_local_data_source.dart';

@LazySingleton(as: ICareLocalDataSource)
class DriftCareLocalDataSource implements ICareLocalDataSource {
  const DriftCareLocalDataSource({required AppDatabase database})
    : _db = database;

  final AppDatabase _db;

  @override
  Stream<List<Fill>> watchFills({required String? bike}) {
    final query = _db.select(_db.fillsTable)
      ..where(
        (row) => bike == null
            ? row.bike.isNull()
            : row.bike.equals(bike) | row.bike.isNull(),
      )
      ..orderBy([
        (row) => OrderingTerm.desc(row.odo),
        (row) => OrderingTerm.desc(row.t),
      ]);
    return _mapErrors(
      query.watch().map(
        (rows) => [for (final row in rows) CareRows.fill(row: row)],
      ),
    );
  }

  @override
  Stream<List<CareRecord>> watchRecords({required String? bike}) => _mapErrors(
    _itemsQuery(bike: bike).watch().map((rows) => CareRows.records(rows: rows)),
  );

  @override
  Stream<BikeReading?> watchReading({required String? bike}) {
    if (bike == null) {
      return Stream<BikeReading?>.value(null);
    }
    return _mapErrors(
      _readingQuery(bike: bike).watchSingleOrNull().map(
        (row) => row == null ? null : CareRows.reading(row: row),
      ),
    );
  }

  @override
  Future<List<CareRecord>> records({required String? bike}) => _run(
    () async => CareRows.records(rows: await _itemsQuery(bike: bike).get()),
  );

  @override
  Future<int> addFill({
    required String? bike,
    required AddFillParams params,
    required int t,
  }) => _run(
    () => _db
        .into(_db.fillsTable)
        .insert(
          FillsTableCompanion.insert(
            bike: Value(bike),
            t: t,
            odo: params.odometerTenths,
            litres: Value(params.litres),
            cost: Value(params.cost),
            full: params.full,
            auto: params.auto,
          ),
        ),
  );

  @override
  Future<void> updateFill({required Fill fill}) => _run(
    () => (_db.update(_db.fillsTable)..where((row) => row.id.equals(fill.id)))
        .write(
          FillsTableCompanion(
            odo: Value(fill.odometerTenths),
            litres: Value(fill.litres),
            cost: Value(fill.cost),
            full: Value(fill.full),
          ),
        ),
  );

  @override
  Future<void> deleteFill({required int id}) => _run(
    () => (_db.delete(_db.fillsTable)..where((row) => row.id.equals(id))).go(),
  );

  @override
  Future<void> saveRecord({
    required String? bike,
    required CareRecord record,
  }) => _run(
    () => _db
        .into(_db.itemsTable)
        .insertOnConflictUpdate(
          ItemsTableCompanion.insert(
            bike: bike ?? '',
            item: record.item.code,
            everyKm: Value(record.everyKm),
            doneOdo: Value(record.doneOdometerTenths),
            due: Value(CareRows.dueText(due: record.due)),
          ),
        ),
  );

  @override
  Future<BikeReading?> reading({required String bike}) => _run(() async {
    final row = await _readingQuery(bike: bike).getSingleOrNull();
    return row == null ? null : CareRows.reading(row: row);
  });

  @override
  Future<void> saveReading({
    required String bike,
    required BikeReading reading,
  }) => _run(
    () => _db
        .into(_db.readingsTable)
        .insertOnConflictUpdate(
          ReadingsTableCompanion.insert(
            bike: bike,
            odo: Value(reading.odometerTenths),
            fuel: Value(reading.fuelBars),
            t: reading.t,
          ),
        ),
  );

  SimpleSelectStatement<$ItemsTableTable, ItemRow> _itemsQuery({
    required String? bike,
  }) => _db.select(_db.itemsTable)..where((row) => row.bike.equals(bike ?? ''));

  SimpleSelectStatement<$ReadingsTableTable, ReadingRow> _readingQuery({
    required String bike,
  }) => _db.select(_db.readingsTable)..where((row) => row.bike.equals(bike));

  Stream<T> _mapErrors<T>(Stream<T> source) => source.handleError(
    (Object error) => throw StorageException(cause: error),
    test: (error) => error is! AppException,
  );

  Future<T> _run<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on Object catch (error) {
      throw StorageException(cause: error);
    }
  }
}
