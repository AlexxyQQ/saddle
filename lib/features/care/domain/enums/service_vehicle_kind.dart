import '../../../../core/services/vehicle/domain/enums/vehicle_model.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_series.dart';

enum ServiceVehicleKind {
  scooter,
  motorcycle,
  electric;

  static ServiceVehicleKind of({
    required VehicleModel? model,
    bool ev = false,
  }) {
    if (ev || (model?.ev ?? false)) {
      return ServiceVehicleKind.electric;
    }
    return switch (model?.series) {
      VehicleSeries.raider ||
      VehicleSeries.ronin ||
      VehicleSeries.apache => ServiceVehicleKind.motorcycle,
      _ => ServiceVehicleKind.scooter,
    };
  }

  bool get isElectric => this == ServiceVehicleKind.electric;
}
