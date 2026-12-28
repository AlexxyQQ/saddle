import 'dart:async';
import 'dart:developer' as developer;

import 'package:logger/logger.dart';

import 'enums/log_level.dart';
import 'log_redactor.dart';
import 'redacted_error.dart';

export 'enums/log_level.dart';

final class LogEntry {
  const LogEntry({
    required this.level,
    required this.message,
    required this.time,
    this.name,
    this.error,
    this.stackTrace,
  });

  final LogLevel level;
  final String message;
  final DateTime time;
  final String? name;
  final Object? error;
  final StackTrace? stackTrace;

  String? get redactedError =>
      error == null ? null : LogRedactor.redact(error.toString());
}

abstract interface class ILogSink {
  void write(LogEntry entry);
}

class ConsoleLogSink implements ILogSink {
  ConsoleLogSink({Logger? logger})
    : _logger =
          logger ??
          Logger(
            filter: DevelopmentFilter(),
            printer: PrettyPrinter(methodCount: 0),
            level: Level.trace,
          );

  final Logger _logger;

  @override
  void write(LogEntry entry) {
    final message = entry.name == null
        ? entry.message
        : '[${entry.name}] ${entry.message}';
    final error = entry.redactedError;
    switch (entry.level) {
      case LogLevel.debug:
        _logger.d(message, error: error, stackTrace: entry.stackTrace);
      case LogLevel.info:
        _logger.i(message, error: error, stackTrace: entry.stackTrace);
      case LogLevel.warning:
        _logger.w(message, error: error, stackTrace: entry.stackTrace);
      case LogLevel.error:
        _logger.e(message, error: error, stackTrace: entry.stackTrace);
    }
  }
}

abstract interface class ICrashReporter {
  void log(String message);

  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
    bool fatal = false,
  });
}

class NoopCrashReporter implements ICrashReporter {
  const NoopCrashReporter();

  @override
  void log(String message) {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
    bool fatal = false,
  }) async {}
}

class CrashReporterSink implements ILogSink {
  CrashReporterSink({required ICrashReporter reporter}) : _reporter = reporter;

  final ICrashReporter _reporter;

  @override
  void write(LogEntry entry) {
    final reason = entry.name == null
        ? entry.message
        : '[${entry.name}] ${entry.message}';
    switch (entry.level) {
      case LogLevel.debug:
      case LogLevel.info:
        return;
      case LogLevel.warning:
        _reporter.log(reason);
      case LogLevel.error:
        final message = entry.redactedError;
        if (message == null) {
          _reporter.log(reason);
        } else {
          final error = RedactedError(
            typeName: entry.error.runtimeType.toString(),
            message: message,
          );
          unawaited(
            _reporter
                .recordError(error, entry.stackTrace, reason: reason)
                .catchError((Object e, StackTrace s) {
                  developer.log(
                    'Crash reporter failed',
                    name: 'Logger',
                    error: e,
                    stackTrace: s,
                  );
                }),
          );
        }
    }
  }
}
