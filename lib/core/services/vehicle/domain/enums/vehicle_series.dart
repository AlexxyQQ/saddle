import '../entities/vehicle_specs.dart';
import 'vehicle_model.dart';

enum VehicleSeries {
  ntorq,
  raider,
  ronin,
  apache,
  jupiter,
  iqube;

  VehicleSpecs get specs => switch (this) {
    VehicleSeries.ntorq => VehicleSpecs.ntorq,
    VehicleSeries.raider => VehicleSpecs.raider,
    VehicleSeries.ronin => VehicleSpecs.ronin,
    VehicleSeries.apache => VehicleSpecs.apache,
    VehicleSeries.jupiter => VehicleSpecs.jupiter,
    VehicleSeries.iqube => VehicleSpecs.iqube,
  };

  List<VehicleModel> get models => [
    for (final model in VehicleModel.values)
      if (model.series == this) model,
  ];
}
