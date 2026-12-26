import 'package:injectable/injectable.dart';

import '../entities/crash_alert_texts.dart';
import '../services/crash_alert_service.dart';

@lazySingleton
class PublishCrashAlertTextsUseCase {
  const PublishCrashAlertTextsUseCase({required ICrashAlertService service})
    : _service = service;

  final ICrashAlertService _service;

  void call({required CrashAlertTexts texts}) =>
      _service.publishTexts(texts: texts);
}
