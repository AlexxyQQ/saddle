import 'package:injectable/injectable.dart';

import '../../../../../core/storage/key_value_stores.dart';
import '../../../domain/entities/local_backup_status.dart';

@lazySingleton
class LocalBackupPreferences {
  const LocalBackupPreferences({required IPreferencesStore preferences})
    : _preferences = preferences;

  static const String prefix = 'localBackup.';
  static const String lastBackupKey = '${prefix}lastBackupAt';
  static const String backupCountKey = '${prefix}backupCount';
  static const String latestFileNameKey = '${prefix}latestFileName';
  static const String autoBackupKey = '${prefix}autoBackup';
  static const String autoFailedAtKey = '${prefix}autoFailedAt';
  static const String autoFailureKey = '${prefix}autoFailure';
  static const String fingerprintKey = '${prefix}fingerprint';

  final IPreferencesStore _preferences;

  String? get fingerprint => _preferences.getString(key: fingerprintKey);

  LocalBackupStatus read() => LocalBackupStatus(
    lastBackupAt: _date(key: lastBackupKey),
    backupCount:
        int.tryParse(_preferences.getString(key: backupCountKey) ?? '') ?? 0,
    latestFileName: _preferences.getString(key: latestFileNameKey),
    autoBackup: _preferences.getBool(key: autoBackupKey) ?? true,
    autoBackupFailedAt: _date(key: autoFailedAtKey),
    autoBackupFailureKey: _preferences.getString(key: autoFailureKey),
  );

  Future<void> saveAutoBackup({required bool enabled}) =>
      _preferences.setBool(key: autoBackupKey, value: enabled);

  Future<void> saveLastBackup({required DateTime? at}) => at == null
      ? _preferences.remove(key: lastBackupKey)
      : _preferences.setString(
          key: lastBackupKey,
          value: at.toUtc().toIso8601String(),
        );

  Future<void> saveStorageSummary({
    required int count,
    required String? latestFileName,
  }) async {
    await _preferences.setString(key: backupCountKey, value: '$count');
    if (latestFileName == null) {
      await _preferences.remove(key: latestFileNameKey);
    } else {
      await _preferences.setString(
        key: latestFileNameKey,
        value: latestFileName,
      );
    }
  }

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

  DateTime? _date({required String key}) {
    final value = _preferences.getString(key: key);
    return value == null ? null : DateTime.tryParse(value)?.toLocal();
  }
}
