import 'dart:async';

import '../domain/logger_service.dart';
import 'logger_service.dart';

export '../domain/logger_service.dart';
export 'log_sinks.dart' show ICrashReporter, LogLevel, NoopCrashReporter;

abstract final class AppLogger {
  static final ILoggerService _fallback = LoggerService.platformDefault();

  static ILoggerService get service =>
      Zone.current[AppLogger] as ILoggerService? ?? _fallback;

  static T runWith<T>({
    required ILoggerService logger,
    required T Function() body,
  }) => runZoned(body, zoneValues: {AppLogger: logger});

  static void debug(String message, {String? name}) =>
      service.debug(message, name: name);

  static void info(String message, {String? name}) =>
      service.info(message, name: name);

  static void warning(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String? name,
  }) => service.warning(
    message,
    error: error,
    stackTrace: stackTrace,
    name: name,
  );

  static void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String? name,
  }) =>
      service.error(message, error: error, stackTrace: stackTrace, name: name);
}
