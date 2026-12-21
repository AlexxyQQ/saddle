import 'package:injectable/injectable.dart';

import '../../../../../core/storage/key_value_stores.dart';
import '../../../domain/entities/care_settings.dart';
import 'care_settings_data_source.dart';

@LazySingleton(as: ICareSettingsDataSource)
class PreferencesCareSettingsDataSource implements ICareSettingsDataSource {
  const PreferencesCareSettingsDataSource({required IPreferencesStore prefs})
    : _prefs = prefs;

  static const String refuelDetectKey = 'care.refuelDetect';
  static const String lowFuelAlertKey = 'care.lowFuelAlert';
  static const String lowFuelKmKey = 'care.lowFuelKm';
  static const String remindersKey = 'care.reminders';
  static const String notifiedOnKey = 'care.notifiedOn';

  final IPreferencesStore _prefs;

  @override
  CareSettings read() => CareSettings(
    refuelDetect: _prefs.getBool(key: refuelDetectKey) ?? true,
    lowFuelAlert: _prefs.getBool(key: lowFuelAlertKey) ?? true,
    lowFuelKm:
        int.tryParse(_prefs.getString(key: lowFuelKmKey) ?? '') ??
        CareSettings.defaultLowFuelKm,
    reminders: _prefs.getBool(key: remindersKey) ?? true,
  );

  @override
  Future<void> save({required CareSettings settings}) async {
    await _prefs.setBool(key: refuelDetectKey, value: settings.refuelDetect);
    await _prefs.setBool(key: lowFuelAlertKey, value: settings.lowFuelAlert);
    await _prefs.setString(
      key: lowFuelKmKey,
      value: '${settings.clampedLowFuelKm}',
    );
    await _prefs.setBool(key: remindersKey, value: settings.reminders);
  }

  @override
  String? notifiedOn() => _prefs.getString(key: notifiedOnKey);

  @override
  Future<void> setNotifiedOn({required String day}) =>
      _prefs.setString(key: notifiedOnKey, value: day);
}
