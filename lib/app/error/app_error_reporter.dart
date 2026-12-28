import 'package:flutter/foundation.dart';

import '../../core/services/analytics/domain/analytics_service.dart';
import '../../core/services/logger/data/app_logger.dart';

final class AppErrorReporter {
  AppErrorReporter({
    required IAnalyticsService? Function() analytics,
    required ILoggerService logger,
  }) : _analytics = analytics,
       _logger = logger;

  final IAnalyticsService? Function() _analytics;
  final ILoggerService _logger;

  void install() {
    FlutterError.onError = (details) {
      if (kDebugMode) {
        FlutterError.presentError(details);
      }
      _report(
        source: 'flutter',
        message: 'Flutter framework error',
        error: details.exception,
        stackTrace: details.stack,
      );
    };
    PlatformDispatcher.instance.onError = (error, stackTrace) {
      _report(
        source: 'platform',
        message: 'Uncaught platform error',
        error: error,
        stackTrace: stackTrace,
        fatal: true,
      );
      return true;
    };
  }

  void onGuardError(Object error, StackTrace stackTrace) => _report(
    source: 'guard',
    message: 'Unexpected error caught by guard()',
    error: error,
    stackTrace: stackTrace,
  );

  void onZoneError(Object error, StackTrace stackTrace, {bool fatal = false}) =>
      _report(
        source: 'zone',
        message: 'Uncaught zone error',
        error: error,
        stackTrace: stackTrace,
        fatal: fatal,
      );

  void _report({
    required String source,
    required String message,
    required Object error,
    required StackTrace? stackTrace,
    bool fatal = false,
  }) {
    _logger.error(
      message,
      error: error,
      stackTrace: stackTrace,
      name: 'ErrorReporter',
    );
    try {
      _analytics()?.trackError(source: source, error: error, fatal: fatal);
    } catch (e, s) {
      _logger.warning(
        'Could not record the error in analytics',
        error: e,
        stackTrace: s,
        name: 'ErrorReporter',
      );
    }
  }
}
