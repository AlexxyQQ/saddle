import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/features/care/domain/enums/service_vehicle_kind.dart';

void main() {
  test('scooters, motorcycles and electric models map to their kind', () {
    expect(
      ServiceVehicleKind.of(model: VehicleModel.ntorqU812),
      ServiceVehicleKind.scooter,
    );
    expect(
      ServiceVehicleKind.of(model: VehicleModel.zestU714),
      ServiceVehicleKind.scooter,
    );
    expect(
      ServiceVehicleKind.of(model: VehicleModel.raider),
      ServiceVehicleKind.motorcycle,
    );
    expect(
      ServiceVehicleKind.of(model: VehicleModel.apacheRtr310),
      ServiceVehicleKind.motorcycle,
    );
    expect(
      ServiceVehicleKind.of(model: VehicleModel.ronin),
      ServiceVehicleKind.motorcycle,
    );
    expect(
      ServiceVehicleKind.of(model: VehicleModel.iqubeU829),
      ServiceVehicleKind.electric,
    );
  });

  test('an unknown model is a scooter unless the bike is electric', () {
    expect(ServiceVehicleKind.of(model: null), ServiceVehicleKind.scooter);
    expect(
      ServiceVehicleKind.of(model: null, ev: true),
      ServiceVehicleKind.electric,
    );
    expect(ServiceVehicleKind.electric.isElectric, isTrue);
  });
}
