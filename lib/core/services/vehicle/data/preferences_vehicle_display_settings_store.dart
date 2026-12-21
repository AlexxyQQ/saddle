import 'dart:convert';

import 'package:injectable/injectable.dart';

import '../../../error/app_exception.dart';
import '../../../storage/key_value_stores.dart';
import '../domain/entities/vehicle_display_settings.dart';
import '../domain/vehicle_display_settings_store.dart';
import 'models/vehicle_display_settings_model.dart';

@LazySingleton(as: IVehicleDisplaySettingsStore)
class PreferencesVehicleDisplaySettingsStore
    implements IVehicleDisplaySettingsStore {
  const PreferencesVehicleDisplaySettingsStore({
    required IPreferencesStore prefs,
  }) : _prefs = prefs;

  static const displaySettingsKey = 'vehicle.display';
  final IPreferencesStore _prefs;

  @override
  VehicleDisplaySettings read() {
    final raw = _prefs.getString(key: displaySettingsKey);
    if (raw == null) {
      return const VehicleDisplaySettings();
    }
    try {
      return VehicleDisplaySettingsModel.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      ).toEntity();
    } on Object catch (error) {
      throw StorageException(cause: error);
    }
  }

  @override
  Future<void> save({required VehicleDisplaySettings settings}) =>
      _prefs.setString(
        key: displaySettingsKey,
        value: jsonEncode(
          VehicleDisplaySettingsModel.fromEntity(settings: settings).toJson(),
        ),
      );
}
