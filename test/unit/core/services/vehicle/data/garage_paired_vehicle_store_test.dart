import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/drift_garage_store.dart';
import 'package:saddle/core/services/vehicle/data/garage_paired_vehicle_store.dart';
import 'package:saddle/core/services/vehicle/domain/entities/paired_vehicle.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/storage/database/app_database.dart';

import '../../../../../helpers/in_memory_preferences_store.dart';

void main() {
  late AppDatabase db;
  late DriftGarageStore garage;
  late GaragePairedVehicleStore store;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory());
    garage = DriftGarageStore(database: db, prefs: InMemoryPreferencesStore());
    await garage.load();
    store = GaragePairedVehicleStore(garage: garage);
  });

  tearDown(() => db.close());

  test('reads nothing before a scooter is paired', () {
    expect(store.read(), isNull);
  });

  test('reads the selected garage scooter', () async {
    await garage.add(address: 'AA:01', name: 'Comet');
    await garage.add(address: 'AA:02', name: 'Bolt');
    expect(
      store.read(),
      const PairedVehicle(address: 'AA:02', name: 'Bolt', bleName: 'Bolt'),
    );
    await garage.select(address: 'AA:01');
    expect(store.read()?.address, 'AA:01');
  });

  test('saves a detected model onto the scooter', () async {
    await garage.add(address: 'AA:01', name: 'Comet');
    const detected = PairedVehicle(
      address: 'AA:01',
      name: 'Comet',
      model: VehicleModel.ntorqSmartXonnect,
      detected: true,
    );
    await store.save(vehicle: detected);
    expect(store.read(), detected.copyWith(bleName: 'Comet'));
    expect(garage.current.bikes, hasLength(1));
  });
}
