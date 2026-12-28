import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/app/observers/app_bloc_observer.dart';
import 'package:saddle/core/services/logger/data/app_logger.dart';
import 'package:saddle/core/services/logger/data/log_sinks.dart';
import 'package:saddle/core/services/logger/data/logger_service.dart';

class _Sink implements ILogSink {
  final List<LogEntry> entries = [];

  @override
  void write(LogEntry entry) => entries.add(entry);
}

class _Counter extends Bloc<int, int> {
  _Counter() : super(0);
}

void main() {
  test('events are logged and errors are logged as errors', () async {
    final sink = _Sink();
    const observer = AppBlocObserver();
    final bloc = _Counter();
    final error = StateError('boom');

    AppLogger.runWith(
      logger: LoggerService(sinks: [sink]),
      body: () {
        observer
          ..onEvent(bloc, 1)
          ..onError(bloc, error, StackTrace.empty);
      },
    );

    expect(sink.entries, hasLength(2));
    expect(sink.entries.first.level, LogLevel.debug);
    expect(sink.entries.last.level, LogLevel.error);
    expect(sink.entries.last.error, same(error));
    await bloc.close();
  });
}
