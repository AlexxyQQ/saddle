import 'package:injectable/injectable.dart';

import '../../../storage/key_value_stores.dart';

@lazySingleton
class NotificationPreferences {
  NotificationPreferences({required IPreferencesStore prefs}) : _prefs = prefs;

  static const String enabledKey = 'app_notifications_enabled';
  static const String pendingUnregisterKey = 'push_token_pending_unregister';

  final IPreferencesStore _prefs;

  bool get areEnabled => _prefs.getBool(key: enabledKey) ?? true;

  Future<void> setEnabled({required bool value}) =>
      _prefs.setBool(key: enabledKey, value: value);

  String? get pendingUnregisterToken =>
      _prefs.getString(key: pendingUnregisterKey);

  Future<void> setPendingUnregisterToken({required String? value}) =>
      value == null
      ? _prefs.remove(key: pendingUnregisterKey)
      : _prefs.setString(key: pendingUnregisterKey, value: value);
}
