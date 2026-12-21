import 'package:injectable/injectable.dart';

import '../../../../../core/storage/key_value_stores.dart';
import '../../../domain/entities/drive_backup_status.dart';

@lazySingleton
class DriveBackupPreferences {
  const DriveBackupPreferences({required IPreferencesStore preferences})
    : _preferences = preferences;

  static const String prefix = 'driveBackup.';
  static const String emailKey = '${prefix}email';
  static const String lastBackupKey = '${prefix}lastBackupAt';
  static const String autoBackupKey = '${prefix}autoBackup';
  static const String autoFailedAtKey = '${prefix}autoFailedAt';
  static const String autoFailureKey = '${prefix}autoFailure';
  static const String fingerprintKey = '${prefix}fingerprint';

  final IPreferencesStore _preferences;

  String? get email => _preferences.getString(key: emailKey);

  String? get fingerprint => _preferences.getString(key: fingerprintKey);

  DriveBackupStatus read({required bool available}) => DriveBackupStatus(
    available: available,
    email: email,
    lastBackupAt: _date(key: lastBackupKey),
    autoBackup: _preferences.getBool(key: autoBackupKey) ?? false,
    autoBackupFailedAt: _date(key: autoFailedAtKey),
    autoBackupFailureKey: _preferences.getString(key: autoFailureKey),
  );

  Future<void> saveEmail({required String email}) =>
      _preferences.setString(key: emailKey, value: email);

  Future<void> saveAutoBackup({required bool enabled}) =>
      _preferences.setBool(key: autoBackupKey, value: enabled);

  Future<void> saveLastBackup({required DateTime? at}) => at == null
      ? _preferences.remove(key: lastBackupKey)
      : _preferences.setString(
          key: lastBackupKey,
          value: at.toUtc().toIso8601String(),
        );

  Future<void> saveFingerprint({required String fingerprint}) =>
      _preferences.setString(key: fingerprintKey, value: fingerprint);

  Future<void> saveAutoFailure({
    required DateTime at,
    required String messageKey,
  }) async {
    await _preferences.setString(
      key: autoFailedAtKey,
      value: at.toUtc().toIso8601String(),
    );
    await _preferences.setString(key: autoFailureKey, value: messageKey);
  }

  Future<void> clearAutoFailure() async {
    await _preferences.remove(key: autoFailedAtKey);
    await _preferences.remove(key: autoFailureKey);
  }

  Future<void> clearHistory() async {
    await _preferences.remove(key: lastBackupKey);
    await _preferences.remove(key: fingerprintKey);
    await clearAutoFailure();
  }

  Future<void> clear() => _preferences.removeByPrefix(prefix: prefix);

  DateTime? _date({required String key}) {
    final value = _preferences.getString(key: key);
    return value == null ? null : DateTime.tryParse(value)?.toLocal();
  }
}
