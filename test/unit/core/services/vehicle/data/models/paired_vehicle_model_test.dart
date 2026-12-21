import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/models/paired_vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/entities/paired_vehicle.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';

void main() {
  test('a record saved before the Bluetooth name advertises its name', () {
    final vehicle = PairedVehicleModel.fromJson(const {
      'address': 'AA:01',
      'name': 'TVSRDB1',
      'model': 'raider',
      'detected': false,
    }).toEntity();
    expect(vehicle.bleName, isNull);
    expect(vehicle.advertisedName, 'TVSRDB1');
    expect(vehicle.model, VehicleModel.raider);
  });

  test('a vehicle without a Bluetooth name keeps the old JSON shape', () {
    expect(
      PairedVehicleModel.fromEntity(
        vehicle: const PairedVehicle(address: 'AA:01', name: 'TVS'),
      ).toJson(),
      {'address': 'AA:01', 'name': 'TVS', 'model': null, 'detected': false},
    );
  });

  test('the Bluetooth name round-trips as ble_name', () {
    const vehicle = PairedVehicle(
      address: 'AA:01',
      name: 'Comet',
      bleName: 'TVSRDB1',
    );
    final json = PairedVehicleModel.fromEntity(vehicle: vehicle).toJson();
    expect(json['ble_name'], 'TVSRDB1');
    expect(PairedVehicleModel.fromJson(json).toEntity(), vehicle);
  });
}
