import 'package:injectable/injectable.dart';

import '../../../storage/key_value_stores.dart';
import '../domain/cluster_settings_store.dart';

@LazySingleton(as: IClusterSettingsStore)
class PreferencesClusterSettingsStore implements IClusterSettingsStore {
  const PreferencesClusterSettingsStore({required IPreferencesStore prefs})
    : _prefs = prefs;

  static const String levelKey = 'vehicle.cluster.brightness';
  static const String cutoffKey = 'vehicle.cluster.turnSignalCutoff';

  final IPreferencesStore _prefs;

  @override
  int? get brightnessLevel {
    final raw = _prefs.getString(key: levelKey);
    return raw == null ? null : int.tryParse(raw);
  }

  @override
  bool? get turnSignalCutoff => _prefs.getBool(key: cutoffKey);

  @override
  Future<void> setBrightnessLevel({required int level}) =>
      _prefs.setString(key: levelKey, value: '$level');

  @override
  Future<void> setTurnSignalCutoff({required bool enabled}) =>
      _prefs.setBool(key: cutoffKey, value: enabled);
}
