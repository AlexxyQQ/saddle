import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/app/bootstrap.dart';
import 'package:saddle/app/error/startup_error_app.dart';
import 'package:saddle/core/services/logger/data/log_sinks.dart';
import 'package:saddle/core/services/logger/data/logger_service.dart';

class _Sink implements ILogSink {
  final List<LogEntry> entries = [];

  @override
  void write(LogEntry entry) => entries.add(entry);
}

void main() {
  testWidgets('a fatal startup error shows the fallback app and is logged', (
    tester,
  ) async {
    final sink = _Sink();
    var builderCalled = false;

    await Bootstrap.run(
      logger: LoggerService(sinks: [sink]),
      initializers: () async => throw StateError('startup failed'),
      builder: (_) {
        builderCalled = true;
        return const SizedBox();
      },
    );
    await tester.pump();

    expect(find.byType(StartupErrorApp), findsOneWidget);
    expect(find.byKey(const Key('startup_error_message')), findsOneWidget);
    expect(builderCalled, isFalse);
    expect(sink.entries.where((e) => e.level == LogLevel.error), isNotEmpty);
  });
}
