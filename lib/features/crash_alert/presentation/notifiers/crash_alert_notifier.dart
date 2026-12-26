import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../domain/entities/crash_alert_texts.dart';
import '../../domain/entities/crash_countdown.dart';
import '../../domain/usecases/publish_crash_alert_texts_use_case.dart';
import '../../domain/usecases/start_crash_alert_use_case.dart';

@lazySingleton
class CrashAlertNotifier with WidgetsBindingObserver {
  CrashAlertNotifier({
    required PublishCrashAlertTextsUseCase publish,
    required StartCrashAlertUseCase start,
  }) : _publish = publish,
       _start = start;

  final PublishCrashAlertTextsUseCase _publish;
  final StartCrashAlertUseCase _start;
  bool _started = false;

  void start() {
    if (_started) {
      return;
    }
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    refreshTexts();
    unawaited(_start());
  }

  void refreshTexts() => _publishTexts();

  @disposeMethod
  void stop() {
    WidgetsBinding.instance.removeObserver(this);
    _started = false;
  }

  @override
  void didChangeLocales(List<Locale>? locales) => _publishTexts();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _publishTexts();
    }
  }

  void _publishTexts() => _publish(
    texts: CrashAlertTexts(
      title: LocaleKeys.features_crashAlert_notification_title.tr(),
      body: LocaleKeys.features_crashAlert_notification_body.tr(
        namedArgs: {'seconds': '${CrashCountdown.length.inSeconds}'},
      ),
      okLabel: LocaleKeys.features_crashAlert_ok.tr(),
      endBody: LocaleKeys.features_crashAlert_notification_ended.tr(),
      smsTemplate: LocaleKeys.features_crashAlert_sms_body.tr(
        namedArgs: {'map_links': CrashAlertTexts.linkToken},
      ),
      noPositionText: LocaleKeys.features_crashAlert_sms_noPosition.tr(),
    ),
  );
}
