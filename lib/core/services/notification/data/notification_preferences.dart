import 'package:injectable/injectable.dart';

import '../../../storage/key_value_stores.dart';

@lazySingleton
class NotificationPreferences {
  NotificationPreferences({required IPreferencesStore prefs}) : _prefs = prefs;

  static const String enabledKey = 'app_notifications_enabled';

  final IPreferencesStore _prefs;

  bool get areEnabled => _prefs.getBool(key: enabledKey) ?? true;

  Future<void> setEnabled({required bool value}) =>
      _prefs.setBool(key: enabledKey, value: value);
}
