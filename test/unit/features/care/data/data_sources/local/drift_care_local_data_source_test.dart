import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/storage/database/app_database.dart';
import 'package:saddle/features/care/data/data_sources/local/drift_care_local_data_source.dart';
import 'package:saddle/features/care/domain/entities/bike_reading.dart';
import 'package:saddle/features/care/domain/entities/care_record.dart';
import 'package:saddle/features/care/domain/enums/care_item.dart';
import 'package:saddle/features/care/domain/params/add_fill_params.dart';

void main() {
  late AppDatabase db;
  late DriftCareLocalDataSource local;

  setUp(() {
    db = AppDatabase(executor: NativeDatabase.memory());
    local = DriftCareLocalDataSource(database: db);
  });

  tearDown(() => db.close());

  Future<int> add(String? bike, int odo, {int t = 0, double? litres}) =>
      local.addFill(
        bike: bike,
        params: AddFillParams(odometerTenths: odo, full: true, litres: litres),
        t: t,
      );

  test('tables and columns match the care schema', () {
    expect(db.fillsTable.actualTableName, 'fills');
    expect(db.itemsTable.actualTableName, 'items');
    expect(db.readingsTable.actualTableName, 'readings');
    expect(db.fillsTable.$columns.map((column) => column.name), [
      'id',
      'bike',
      't',
      'odo',
      'litres',
      'cost',
      'full',
      'auto',
    ]);
    expect(db.itemsTable.$columns.map((column) => column.name), [
      'bike',
      'item',
      'every_km',
      'done_odo',
      'due',
    ]);
    expect(db.readingsTable.$columns.map((column) => column.name), [
      'bike',
      'odo',
      'fuel',
      't',
    ]);
  });

  test(
    'fills list newest odometer first with unassigned fills shared',
    () async {
      await add('A', 1000, t: 1);
      await add('A', 2000, t: 2);
      await add('A', 2000, t: 3);
      await add(null, 1500, t: 4);
      await add('B', 9000, t: 5);

      final fills = await local.watchFills(bike: 'A').first;
      expect(fills.map((fill) => (fill.odometerTenths, fill.t)), [
        (2000, 3),
        (2000, 2),
        (1500, 4),
        (1000, 1),
      ]);
      final unassigned = await local.watchFills(bike: null).first;
      expect(unassigned.single.odometerTenths, 1500);
      expect(unassigned.single.bike, isNull);
    },
  );

  test('a fill round-trips its values', () async {
    final id = await local.addFill(
      bike: 'A',
      params: const AddFillParams(
        odometerTenths: 1234,
        full: false,
        litres: 3.5,
        cost: 350,
        auto: true,
      ),
      t: 42,
    );
    final fill = (await local.watchFills(bike: 'A').first).single;
    expect(fill.id, id);
    expect(fill.t, 42);
    expect(fill.litres, 3.5);
    expect(fill.cost, 350);
    expect(fill.full, isFalse);
    expect(fill.auto, isTrue);
  });

  test('update edits odometer, litres, cost and full', () async {
    final id = await add('A', 1000);
    final fill = (await local.watchFills(bike: 'A').first).single;
    await local.updateFill(
      fill: fill.copyWith(
        odometerTenths: 1100,
        litres: 4.2,
        cost: 420,
        full: false,
      ),
    );
    final updated = (await local.watchFills(bike: 'A').first).single;
    expect(updated.id, id);
    expect(updated.odometerTenths, 1100);
    expect(updated.litres, 4.2);
    expect(updated.cost, 420);
    expect(updated.full, isFalse);
    expect(updated.auto, fill.auto);
  });

  test('delete removes only that fill', () async {
    final first = await add('A', 1000);
    await add('A', 2000);
    await local.deleteFill(id: first);
    final fills = await local.watchFills(bike: 'A').first;
    expect(fills.single.odometerTenths, 2000);
  });

  test('records fill every item with defaults until saved', () async {
    final records = await local.records(bike: 'A');
    expect(records.map((record) => record.item), CareItem.values);
    expect(records.first, CareRecord.initial(item: CareItem.engineOil));
  });

  test('saving a record upserts it per bike', () async {
    final due = DateTime(2027, 3, 9);
    await local.saveRecord(
      bike: 'A',
      record: const CareRecord(
        item: CareItem.engineOil,
        everyKm: 2500,
        doneOdometerTenths: 1000,
      ),
    );
    await local.saveRecord(
      bike: 'A',
      record: const CareRecord(
        item: CareItem.engineOil,
        everyKm: 3500,
        doneOdometerTenths: 2000,
      ),
    );
    await local.saveRecord(
      bike: 'A',
      record: CareRecord(item: CareItem.puc, due: due),
    );

    final records = await local.watchRecords(bike: 'A').first;
    final oil = records.firstWhere((r) => r.item == CareItem.engineOil);
    expect(oil.everyKm, 3500);
    expect(oil.doneOdometerTenths, 2000);
    expect(records.firstWhere((r) => r.item == CareItem.puc).due, due);
    expect(
      (await local.records(bike: 'B')).first,
      CareRecord.initial(item: CareItem.engineOil),
    );
    final rows = await db.select(db.itemsTable).get();
    expect(rows.map((row) => (row.item, row.due)), [
      ('ENGINE_OIL', null),
      ('PUC', '2027-03-09'),
    ]);
  });

  test('records without a bike are stored under an empty bike', () async {
    await local.saveRecord(
      bike: null,
      record: const CareRecord(item: CareItem.brakes, doneOdometerTenths: 5),
    );
    final row = await db.select(db.itemsTable).getSingle();
    expect(row.bike, '');
    expect(
      (await local.records(
        bike: null,
      )).firstWhere((r) => r.item == CareItem.brakes).doneOdometerTenths,
      5,
    );
  });

  test('unknown item codes are skipped', () async {
    await db
        .into(db.itemsTable)
        .insert(ItemsTableCompanion.insert(bike: 'A', item: 'CHAIN'));
    final records = await local.records(bike: 'A');
    expect(records, hasLength(CareItem.values.length));
  });

  test('a reading upserts per bike and streams', () async {
    expect(await local.reading(bike: 'A'), isNull);
    await local.saveReading(
      bike: 'A',
      reading: const BikeReading(t: 1, odometerTenths: 100, fuelBars: 3),
    );
    await local.saveReading(
      bike: 'A',
      reading: const BikeReading(t: 2, odometerTenths: 200, fuelBars: 4),
    );
    expect(
      await local.reading(bike: 'A'),
      const BikeReading(t: 2, odometerTenths: 200, fuelBars: 4),
    );
    expect(
      await local.watchReading(bike: 'A').first,
      const BikeReading(t: 2, odometerTenths: 200, fuelBars: 4),
    );
    expect(await local.watchReading(bike: null).first, isNull);
    expect(await db.select(db.readingsTable).get(), hasLength(1));
  });

  test('watching fills reacts to inserts', () async {
    final counts = local
        .watchFills(bike: 'A')
        .map((fills) => fills.length)
        .take(2)
        .toList();
    await pumpEventQueue();
    await add('A', 100);
    expect(await counts, [0, 1]);
  });

  test('a failing query throws a storage exception', () async {
    await db.customStatement('DROP TABLE fills');
    await expectLater(
      local.deleteFill(id: 1),
      throwsA(isA<StorageException>()),
    );
    await expectLater(
      local.watchFills(bike: 'A').first,
      throwsA(isA<StorageException>()),
    );
  });
}
