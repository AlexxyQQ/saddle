import 'package:injectable/injectable.dart';

import '../../../../../core/storage/key_value_stores.dart';
import 'ride_settings_data_source.dart';

@LazySingleton(as: IRideSettingsDataSource)
class PreferencesRideSettingsDataSource implements IRideSettingsDataSource {
  const PreferencesRideSettingsDataSource({required IPreferencesStore prefs})
    : _prefs = prefs;

  static const String recordRidesKey = 'analytics.recordRides';

  final IPreferencesStore _prefs;

  @override
  bool recordRides() => _prefs.getBool(key: recordRidesKey) ?? true;

  @override
  Future<void> setRecordRides({required bool enabled}) =>
      _prefs.setBool(key: recordRidesKey, value: enabled);
}
