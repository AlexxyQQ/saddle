import 'dart:convert';

import '../../../error/app_exception.dart';
import '../../../storage/key_value_stores.dart';
import '../domain/entities/paired_vehicle.dart';
import '../domain/paired_vehicle_store.dart';
import 'models/paired_vehicle_model.dart';

class PreferencesPairedVehicleStore implements IPairedVehicleStore {
  const PreferencesPairedVehicleStore({required IPreferencesStore prefs})
    : _prefs = prefs;
  static const pairedVehicleKey = 'scooter.paired';
  final IPreferencesStore _prefs;

  @override
  PairedVehicle? read() {
    final raw = _prefs.getString(key: pairedVehicleKey);
    if (raw == null) {
      return null;
    }
    try {
      return PairedVehicleModel.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      ).toEntity();
    } on Object catch (error) {
      throw StorageException(cause: error);
    }
  }

  @override
  Future<void> save({required PairedVehicle vehicle}) => _prefs.setString(
    key: pairedVehicleKey,
    value: jsonEncode(PairedVehicleModel.fromEntity(vehicle: vehicle).toJson()),
  );
}
