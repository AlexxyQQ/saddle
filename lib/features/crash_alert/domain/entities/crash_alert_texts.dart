import 'package:freezed_annotation/freezed_annotation.dart';

part 'crash_alert_texts.freezed.dart';

@freezed
abstract class CrashAlertTexts with _$CrashAlertTexts {
  const CrashAlertTexts._();

  const factory CrashAlertTexts({
    required String title,
    required String body,
    required String okLabel,
    required String endBody,
    required String smsTemplate,
    required String noPositionText,
  }) = _CrashAlertTexts;

  static const String linkToken = '{map_links}';

  String smsBody({required String? mapLinks}) =>
      smsTemplate.replaceAll(linkToken, mapLinks ?? noPositionText);
}
