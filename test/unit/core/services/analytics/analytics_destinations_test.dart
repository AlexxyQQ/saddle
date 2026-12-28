import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/analytics/data/destinations/api_analytics_destination.dart';
import 'package:saddle/core/services/analytics/data/destinations/local_analytics_destination.dart';
import 'package:saddle/core/services/analytics/domain/analytics_event.dart';
import 'package:saddle/core/services/analytics/domain/analytics_rejected_exception.dart';
import 'package:saddle/core/services/analytics/domain/enums/analytics_event_type.dart';

import '../../network/helpers/fake_http_adapter.dart';
import 'helpers/in_memory_analytics_storage.dart';

final _event = AnalyticsEvent(
  id: 'e1',
  type: AnalyticsEventType.action,
  name: 'todo_create',
  occurredAt: DateTime.utc(2026, 1, 1, 10),
  anonymousId: 'anon-1',
  sessionId: 'session-1',
  userId: 'user-1',
  correlationId: 'e1',
  parameters: const {'title_length': 8, 'is_done': true},
);

void main() {
  group('ApiAnalyticsDestination', () {
    late FakeHttpAdapter adapter;
    late ApiAnalyticsDestination destination;

    setUp(() {
      adapter = FakeHttpAdapter((_) async => jsonBody(null, 204));
      destination = ApiAnalyticsDestination(
        dio: Dio()..httpClientAdapter = adapter,
        endpoint: 'https://analytics.example.com/v1/events',
      );
    });

    test('posts the batch with identity and correlation per event', () async {
      await destination.send(events: [_event]);

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.uri.toString(), 'https://analytics.example.com/v1/events');
      final body = jsonDecode(jsonEncode(request.data)) as Map<String, Object?>;
      expect(body['events'], [
        {
          'id': 'e1',
          'type': 'action',
          'name': 'todo_create',
          'occurred_at': '2026-01-01T10:00:00.000Z',
          'anonymous_id': 'anon-1',
          'session_id': 'session-1',
          'user_id': 'user-1',
          'correlation_id': 'e1',
          'parameters': {'title_length': 8, 'is_done': true},
        },
      ]);
    });

    test('never attaches credentials', () async {
      await destination.send(events: [_event]);

      expect(
        adapter.requests.single.headers.keys.map((k) => k.toLowerCase()),
        isNot(contains('authorization')),
      );
    });

    test('throws when the server does not acknowledge the batch', () {
      adapter.handler = (_) async => jsonBody(null, 503);

      expect(destination.send(events: [_event]), throwsA(isA<DioException>()));
    });

    test('a non-retryable 4xx is reported as rejected', () {
      adapter.handler = (_) async => jsonBody(null, 400);

      expect(
        destination.send(events: [_event]),
        throwsA(
          isA<AnalyticsRejectedException>().having(
            (e) => e.statusCode,
            'statusCode',
            400,
          ),
        ),
      );
    });

    test('408, 429 and 5xx stay retryable', () async {
      for (final status in [408, 429, 500, 503]) {
        adapter.handler = (_) async => jsonBody(null, status);
        await expectLater(
          destination.send(events: [_event]),
          throwsA(isA<DioException>()),
          reason: 'HTTP $status',
        );
      }
    });

    test('sends nothing for an empty batch', () async {
      await destination.send(events: const []);

      expect(adapter.requests, isEmpty);
    });
  });

  group('LocalAnalyticsDestination', () {
    late InMemoryAnalyticsStorage storage;
    late LocalAnalyticsDestination local;

    setUp(() {
      storage = InMemoryAnalyticsStorage();
      local = LocalAnalyticsDestination(storage: storage);
    });

    test('logout clears the previous user\'s history', () async {
      await local.setUserId(userId: 'user-1');
      await local.send(events: [_event]);
      expect(storage.values, isNotEmpty);

      await local.setUserId(userId: null);

      expect(storage.values, isEmpty);
    });

    test('anonymous history survives signing in and re-announcing', () async {
      await local.setUserId(userId: null);
      await local.send(events: [_event]);
      await local.setUserId(userId: 'user-1');
      await local.setUserId(userId: 'user-1');

      expect(storage.values, isNotEmpty);
    });
  });
}
