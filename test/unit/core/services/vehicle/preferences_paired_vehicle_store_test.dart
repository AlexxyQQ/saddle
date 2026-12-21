import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/preferences_paired_vehicle_store.dart';
import 'package:saddle/core/services/vehicle/domain/entities/paired_vehicle.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';

import '../../../../helpers/in_memory_preferences_store.dart';

void main() {
  test(
    'reads the existing onboarding format and round-trips a replacement',
    () async {
      final prefs = InMemoryPreferencesStore();
      final store = PreferencesPairedVehicleStore(prefs: prefs);
      expect(store.read(), isNull);
      await prefs.setString(
        key: 'scooter.paired',
        value: '{"address":"old","name":"Old LCD"}',
      );
      expect(
        store.read(),
        const PairedVehicle(address: 'old', name: 'Old LCD'),
      );
      const vehicle = PairedVehicle(address: 'new', name: 'My LCD');
      await store.save(vehicle: vehicle);
      expect(PreferencesPairedVehicleStore(prefs: prefs).read(), vehicle);
    },
  );

  test('a stored model and detected flag round-trip', () async {
    final prefs = InMemoryPreferencesStore();
    final store = PreferencesPairedVehicleStore(prefs: prefs);
    const vehicle = PairedVehicle(
      address: 'a',
      name: 'LCD',
      model: VehicleModel.ntorqSmartXonnect,
      detected: true,
    );
    await store.save(vehicle: vehicle);
    expect(store.read(), vehicle);
    expect(store.read()!.picked, isNull);
    expect(store.read()!.detectedModel, VehicleModel.ntorqSmartXonnect);
  });

  test('an unknown model name reads as Auto', () async {
    final prefs = InMemoryPreferencesStore();
    await prefs.setString(
      key: 'scooter.paired',
      value: '{"address":"a","name":"LCD","model":"gone","detected":true}',
    );
    expect(
      PreferencesPairedVehicleStore(prefs: prefs).read(),
      const PairedVehicle(address: 'a', name: 'LCD'),
    );
  });
}
