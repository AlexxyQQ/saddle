import 'package:freezed_annotation/freezed_annotation.dart';

import 'emergency_contact.dart';

part 'crash_alert_settings.freezed.dart';

@freezed
abstract class CrashAlertSettings with _$CrashAlertSettings {
  const CrashAlertSettings._();

  const factory CrashAlertSettings({
    @Default(false) bool enabled,
    @Default(<EmergencyContact>[]) List<EmergencyContact> contacts,
  }) = _CrashAlertSettings;

  static const int maxContacts = 5;

  bool get canAddContact => contacts.length < maxContacts;

  bool get hasContacts => contacts.isNotEmpty;
}
