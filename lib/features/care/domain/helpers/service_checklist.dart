import '../enums/service_vehicle_kind.dart';
import '../enums/service_work.dart';

abstract final class ServiceChecklist {
  static bool isMajor({required int sequence}) =>
      sequence >= 3 && sequence.isOdd;

  static List<ServiceWork> of({
    required ServiceVehicleKind vehicle,
    required int sequence,
  }) {
    final major = isMajor(sequence: sequence);
    return switch (vehicle) {
      ServiceVehicleKind.electric => [
        ServiceWork.brakeCheck,
        ServiceWork.tyreCheck,
        ServiceWork.lightsCheck,
        ServiceWork.evBatteryHealth,
        ServiceWork.evSoftware,
        if (major) ServiceWork.batteryCheck,
      ],
      ServiceVehicleKind.scooter => [
        ServiceWork.engineOilChange,
        ServiceWork.oilFilterClean,
        major ? ServiceWork.airFilterReplace : ServiceWork.airFilterClean,
        major ? ServiceWork.sparkPlugReplace : ServiceWork.sparkPlugCheck,
        if (sequence >= 2) ServiceWork.cvtInspection,
        if (major) ServiceWork.gearOilChange,
        ServiceWork.brakeCheck,
        ServiceWork.tyreCheck,
        ServiceWork.batteryCheck,
        ServiceWork.lightsCheck,
      ],
      ServiceVehicleKind.motorcycle => [
        ServiceWork.engineOilChange,
        ServiceWork.oilFilterClean,
        major ? ServiceWork.airFilterReplace : ServiceWork.airFilterClean,
        major ? ServiceWork.sparkPlugReplace : ServiceWork.sparkPlugCheck,
        ServiceWork.chainCare,
        if (major) ServiceWork.fuelSystemClean,
        ServiceWork.brakeCheck,
        ServiceWork.tyreCheck,
        ServiceWork.batteryCheck,
        ServiceWork.lightsCheck,
      ],
    };
  }
}
