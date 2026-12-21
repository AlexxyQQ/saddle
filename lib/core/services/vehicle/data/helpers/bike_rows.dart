import 'package:drift/drift.dart';

import '../../../../storage/database/app_database.dart';
import '../../domain/entities/garage_bike.dart';
import '../../domain/entities/vehicle_profile.dart';
import '../../domain/enums/vehicle_model.dart';

abstract final class BikeRows {
  static GarageBike bike({required BikeRow row}) {
    final model = VehicleModel.values
        .where((model) => model.name == row.model)
        .firstOrNull;
    return GarageBike(
      address: row.address,
      name: row.name ?? row.address,
      model: model,
      detected: model != null && row.detected,
      added: DateTime.fromMillisecondsSinceEpoch(row.added * 1000),
      displayCode: row.displayCode,
      bleName: row.bleName,
      profile: profile(row: row),
    );
  }

  static VehicleProfile profile({required BikeRow row}) => VehicleProfile(
    registration: row.registration,
    purchaseDate: _date(seconds: row.purchaseDate),
    purchaseOdometerKm: row.purchaseOdometerKm,
    tankLitres: row.tankLitres,
    ratedKmpl: row.ratedKmpl,
    learnedKmpl: row.learnedKmpl,
    fuelAnchorOdometerTenths: row.fuelAnchorOdometerTenths,
    fuelAnchorLitres: row.fuelAnchorLitres,
    fullRangeKm: row.fullRangeKm,
    lastServiceDate: _date(seconds: row.lastServiceDate),
    lastServiceOdometerKm: row.lastServiceOdometerKm,
    serviceIntervalKm: row.serviceIntervalKm,
    serviceIntervalMonths: row.serviceIntervalMonths,
    insuranceExpiry: _date(seconds: row.insuranceExpiry),
    pucExpiry: _date(seconds: row.pucExpiry),
    notes: row.notes,
  );

  static BikesTableCompanion companion({required VehicleProfile profile}) =>
      BikesTableCompanion(
        registration: Value(_text(value: profile.registration)),
        purchaseDate: Value(_seconds(date: profile.purchaseDate)),
        purchaseOdometerKm: Value(profile.purchaseOdometerKm),
        tankLitres: Value(profile.tankLitres),
        ratedKmpl: Value(profile.ratedKmpl),
        learnedKmpl: Value(profile.learnedKmpl),
        fuelAnchorOdometerTenths: Value(profile.fuelAnchorOdometerTenths),
        fuelAnchorLitres: Value(profile.fuelAnchorLitres),
        fullRangeKm: Value(profile.fullRangeKm),
        lastServiceDate: Value(_seconds(date: profile.lastServiceDate)),
        lastServiceOdometerKm: Value(profile.lastServiceOdometerKm),
        serviceIntervalKm: Value(profile.serviceIntervalKm),
        serviceIntervalMonths: Value(profile.serviceIntervalMonths),
        insuranceExpiry: Value(_seconds(date: profile.insuranceExpiry)),
        pucExpiry: Value(_seconds(date: profile.pucExpiry)),
        notes: Value(_text(value: profile.notes)),
      );

  static DateTime? _date({required int? seconds}) => seconds == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

  static int? _seconds({required DateTime? date}) =>
      date == null ? null : date.millisecondsSinceEpoch ~/ 1000;

  static String? _text({required String? value}) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
