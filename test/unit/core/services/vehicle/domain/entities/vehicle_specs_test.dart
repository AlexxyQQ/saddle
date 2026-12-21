import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_specs.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_series.dart';

void main() {
  test('every fuel model has a tank and a typical mileage', () {
    for (final model in VehicleModel.values.where((model) => !model.ev)) {
      final specs = model.specs;
      expect(specs.tankLitres, greaterThan(0), reason: model.name);
      expect(specs.typicalKmpl, greaterThan(0), reason: model.name);
      expect(specs.fullRangeKm, isNull, reason: model.name);
    }
  });

  test('every electric model has a full range and no tank', () {
    for (final model in VehicleModel.values.where((model) => model.ev)) {
      final specs = model.specs;
      expect(specs.fullRangeKm, greaterThan(0), reason: model.name);
      expect(specs.tankLitres, isNull, reason: model.name);
      expect(specs.typicalKmpl, isNull, reason: model.name);
    }
  });

  test('every model has an ascending free service plan', () {
    for (final model in VehicleModel.values) {
      final services = model.specs.freeServices;
      expect(services, isNotEmpty, reason: model.name);
      expect(model.specs.serviceIntervalKm, greaterThan(0));
      expect(model.specs.serviceIntervalMonths, greaterThan(0));
      for (var i = 1; i < services.length; i++) {
        expect(services[i].km, greaterThan(services[i - 1].km));
        expect(services[i].months, greaterThan(services[i - 1].months));
      }
    }
  });

  test('models resolve to their series unless they differ', () {
    expect(VehicleModel.ntorqU716.specs, VehicleSeries.ntorq.specs);
    expect(VehicleModel.raider.specs, VehicleSpecs.raider);
    expect(VehicleModel.zestU714.specs, VehicleSpecs.zest);
    expect(VehicleModel.apacheRr310.specs, VehicleSpecs.apache310);
    expect(VehicleModel.apacheU449.specs, VehicleSpecs.apache);
    expect(VehicleModel.ronin.specs, VehicleSpecs.ronin);
    expect(VehicleModel.iqubeU467.specs, VehicleSpecs.iqube);
  });

  test('the NTorq plan starts with a one month free service', () {
    final first = VehicleSpecs.ntorq.freeServices.first;
    expect(first.months, 1);
    expect(first.km, inInclusiveRange(750, 1000));
  });
}
