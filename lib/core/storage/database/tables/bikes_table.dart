import 'package:drift/drift.dart';

@DataClassName('BikeRow')
class BikesTable extends Table {
  @override
  String get tableName => 'bikes';

  TextColumn get address => text()();
  TextColumn get name => text().nullable()();
  TextColumn get model => text().nullable()();
  TextColumn get bleName => text().named('ble_name').nullable()();
  IntColumn get added => integer()();
  IntColumn get displayCode => integer().named('display_code').nullable()();
  TextColumn get registration => text().nullable()();
  IntColumn get purchaseDate => integer().named('purchase_date').nullable()();
  IntColumn get purchaseOdometerKm =>
      integer().named('purchase_odometer_km').nullable()();
  RealColumn get tankLitres => real().named('tank_litres').nullable()();
  RealColumn get ratedKmpl => real().named('rated_kmpl').nullable()();
  RealColumn get learnedKmpl => real().named('learned_kmpl').nullable()();
  IntColumn get fullRangeKm => integer().named('full_range_km').nullable()();
  IntColumn get lastServiceDate =>
      integer().named('last_service_date').nullable()();
  IntColumn get lastServiceOdometerKm =>
      integer().named('last_service_odometer_km').nullable()();
  IntColumn get serviceIntervalKm =>
      integer().named('service_interval_km').nullable()();
  IntColumn get serviceIntervalMonths =>
      integer().named('service_interval_months').nullable()();
  IntColumn get insuranceExpiry =>
      integer().named('insurance_expiry').nullable()();
  IntColumn get pucExpiry => integer().named('puc_expiry').nullable()();
  TextColumn get notes => text().nullable()();
  BoolColumn get detected => boolean().withDefault(const Constant(false))();
  IntColumn get fuelAnchorOdometerTenths =>
      integer().named('fuel_anchor_odo').nullable()();
  RealColumn get fuelAnchorLitres =>
      real().named('fuel_anchor_litres').nullable()();

  @override
  Set<Column<Object>> get primaryKey => {address};
}
