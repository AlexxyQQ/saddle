import '../../../../core/services/vehicle/domain/entities/vehicle_profile.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_specs.dart';
import '../entities/care_record.dart';
import '../enums/care_item.dart';

abstract final class CareIntervals {
  static CareRecord effective({
    required CareRecord record,
    required VehicleProfile profile,
    required VehicleSpecs specs,
  }) {
    switch (record.item) {
      case CareItem.engineOil:
        final stock = record.item.defaultEveryKm;
        if (record.everyKm != stock) {
          return record;
        }
        final interval = profile.serviceIntervalKm;
        final every = interval != null && interval > 0
            ? interval
            : specs.serviceIntervalKm;
        return record.copyWith(everyKm: every);
      case CareItem.insurance:
        return record.due == null && profile.insuranceExpiry != null
            ? record.copyWith(due: profile.insuranceExpiry)
            : record;
      case CareItem.puc:
        return record.due == null && profile.pucExpiry != null
            ? record.copyWith(due: profile.pucExpiry)
            : record;
      case CareItem.airFilter || CareItem.brakes || CareItem.sparkPlug:
        return record;
    }
  }

  static List<CareRecord> effectiveAll({
    required List<CareRecord> records,
    required VehicleProfile profile,
    required VehicleSpecs specs,
  }) => [
    for (final record in records)
      effective(record: record, profile: profile, specs: specs),
  ];
}
