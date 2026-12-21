import '../../../../core/storage/database/app_database.dart';
import '../../domain/entities/bike_reading.dart';
import '../../domain/entities/care_record.dart';
import '../../domain/entities/fill.dart';
import '../../domain/enums/care_item.dart';

abstract final class CareRows {
  static Fill fill({required FillRow row}) => Fill(
    id: row.id,
    bike: row.bike,
    t: row.t,
    odometerTenths: row.odo,
    litres: row.litres,
    cost: row.cost,
    full: row.full,
    auto: row.auto,
  );

  static CareRecord? record({required ItemRow row}) {
    final item = CareItem.fromCode(code: row.item);
    if (item == null) {
      return null;
    }
    return CareRecord(
      item: item,
      everyKm: row.everyKm,
      doneOdometerTenths: row.doneOdo,
      due: row.due == null ? null : DateTime.tryParse(row.due!),
    );
  }

  static List<CareRecord> records({required List<ItemRow> rows}) {
    final saved = {
      for (final record
          in rows.map((row) => CareRows.record(row: row)).nonNulls)
        record.item: record,
    };
    return [
      for (final item in CareItem.values)
        saved[item] ?? CareRecord.initial(item: item),
    ];
  }

  static BikeReading reading({required ReadingRow row}) =>
      BikeReading(odometerTenths: row.odo, fuelBars: row.fuel, t: row.t);

  static String? dueText({required DateTime? due}) => due == null
      ? null
      : '${due.year.toString().padLeft(4, '0')}-'
            '${due.month.toString().padLeft(2, '0')}-'
            '${due.day.toString().padLeft(2, '0')}';
}
