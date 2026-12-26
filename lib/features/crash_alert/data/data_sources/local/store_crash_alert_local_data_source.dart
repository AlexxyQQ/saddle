import 'dart:convert';

import 'package:injectable/injectable.dart';

import '../../../../../core/error/app_exception.dart';
import '../../../../../core/storage/encrypted_hive_store.dart';
import '../../../../../core/storage/key_value_stores.dart';
import '../../models/crash_countdown_model.dart';
import '../../models/emergency_contact_model.dart';
import 'crash_alert_local_data_source.dart';

@LazySingleton(as: ICrashAlertLocalDataSource)
class StoreCrashAlertLocalDataSource implements ICrashAlertLocalDataSource {
  const StoreCrashAlertLocalDataSource({
    required IPreferencesStore prefs,
    required EncryptedHiveStore records,
  }) : _prefs = prefs,
       _records = records;

  static const String enabledKey = 'crash_alert.enabled';
  static const String contactsKey = 'crash_alert_contacts';
  static const String countdownKey = 'crash_alert_countdown';

  final IPreferencesStore _prefs;
  final EncryptedHiveStore _records;

  @override
  bool readEnabled() => _prefs.getBool(key: enabledKey) ?? false;

  @override
  Future<void> writeEnabled({required bool enabled}) =>
      _prefs.setBool(key: enabledKey, value: enabled);

  @override
  Future<List<EmergencyContactModel>> readContacts() async {
    final raw = await _records.read(key: contactsKey);
    if (raw == null) {
      return const [];
    }
    final list = _decode<List<dynamic>>(raw);
    return [
      for (final item in list)
        EmergencyContactModel.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
  }

  @override
  Future<void> writeContacts({required List<EmergencyContactModel> contacts}) =>
      _records.write(
        key: contactsKey,
        value: jsonEncode([for (final c in contacts) c.toJson()]),
      );

  @override
  Future<CrashCountdownModel?> readCountdown() async {
    final raw = await _records.read(key: countdownKey);
    if (raw == null) {
      return null;
    }
    return CrashCountdownModel.fromJson(_decode<Map<String, dynamic>>(raw));
  }

  @override
  Future<void> writeCountdown({required CrashCountdownModel countdown}) =>
      _records.write(key: countdownKey, value: jsonEncode(countdown.toJson()));

  @override
  Future<void> clearCountdown() => _records.delete(key: countdownKey);

  T _decode<T>(String raw) {
    try {
      return jsonDecode(raw) as T;
    } on Object catch (error) {
      throw ParseException(cause: error);
    }
  }
}
