import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/network/interceptors/logging_interceptor.dart';
import 'package:saddle/core/services/logger/data/app_logger.dart';
import 'package:saddle/core/services/logger/data/log_redactor.dart';

import 'helpers/fake_http_adapter.dart';

class _CapturingLogger implements ILoggerService {
  final List<String> messages = [];

  @override
  void debug(String message, {String? name}) => messages.add(message);

  @override
  void info(String message, {String? name}) {}

  @override
  void warning(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String? name,
  }) {}

  @override
  void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String? name,
  }) {}
}

void main() {
  test('redacts sensitive URL query parameters, headers, and bodies', () async {
    final logger = _CapturingLogger();
    final adapter = FakeHttpAdapter(
      (_) async => ResponseBody.fromString(
        '{"access_token":"resp-secret","ok":true}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
          'set-cookie': ['session=cookie-secret'],
        },
      ),
    );
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com/'))
      ..httpClientAdapter = adapter
      ..interceptors.add(LoggingInterceptor(logHeaders: true, logBodies: true));

    await AppLogger.runWith(
      logger: logger,
      body: () => dio.post<Object?>(
        'auth/login?token=url-secret',
        data: '{"password":"pw-secret"}',
        options: Options(headers: {'authorization': 'Bearer req-secret'}),
      ),
    );

    final joined = logger.messages.join('\n');
    expect(joined, contains(LogRedactor.mask));
    expect(joined, isNot(contains('url-secret')));
    expect(joined, isNot(contains('req-secret')));
    expect(joined, isNot(contains('pw-secret')));
    expect(joined, isNot(contains('resp-secret')));
    expect(joined, isNot(contains('cookie-secret')));
  });

  test('redacts sensitive URL query parameters on error logs', () async {
    final logger = _CapturingLogger();
    final adapter = FakeHttpAdapter((_) async => jsonBody({}, 500));
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com/'))
      ..httpClientAdapter = adapter
      ..interceptors.add(LoggingInterceptor());

    await AppLogger.runWith(
      logger: logger,
      body: () => expectLater(
        dio.get<Object?>('items?api_key=err-secret'),
        throwsA(isA<DioException>()),
      ),
    );

    final joined = logger.messages.join('\n');
    expect(joined, contains(LogRedactor.mask));
    expect(joined, isNot(contains('err-secret')));
  });
}
