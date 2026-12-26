import '../../../../core/services/vehicle/domain/enums/vehicle_family.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_model.dart';

extension VehicleModelStatus on VehicleModel {
  bool get reportsStatus => !ev;

  bool get hasTrackData =>
      family == VehicleFamily.apache ||
      this == VehicleModel.ntorqSmartXonnect ||
      this == VehicleModel.ntorqN251;

  bool get hasLapList => capabilities.lapTimer;
}
