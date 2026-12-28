import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/analytics/data/firebase/firebase_analytics_event_mapper.dart';
import 'package:saddle/core/services/analytics/domain/analytics_event.dart';
import 'package:saddle/core/services/analytics/domain/enums/analytics_event_type.dart';

void main() {
  const mapper = FirebaseAnalyticsEventMapper();

  AnalyticsEvent event({String? correlationId}) => AnalyticsEvent(
    id: 'e1',
    type: AnalyticsEventType.action,
    name: 'todo_toggle',
    occurredAt: DateTime.utc(2026),
    anonymousId: 'anon-1',
    sessionId: 'session-1',
    userId: 'user-1',
    correlationId: correlationId,
    parameters: const {'is_done': true, 'count': 2, 'filter': 'open'},
  );

  test('maps bools to 1/0 and adds ids for correlation', () {
    expect(mapper.parameters(event: event(correlationId: 'e1')), {
      'is_done': 1,
      'count': 2,
      'filter': 'open',
      'event_id': 'e1',
      'occurred_at': '2026-01-01T00:00:00.000Z',
      'session_id': 'session-1',
      'correlation_id': 'e1',
    });
  });

  test('omits the correlation id when there is none', () {
    expect(
      mapper.parameters(event: event()).containsKey('correlation_id'),
      isFalse,
    );
  });

  test('never forwards identity as an event parameter', () {
    final parameters = mapper.parameters(event: event()).values;
    expect(parameters, isNot(contains('user-1')));
    expect(parameters, isNot(contains('anon-1')));
  });

  test('renames events that collide with reserved Firebase names', () {
    AnalyticsEvent named(String name) => AnalyticsEvent(
      id: 'e1',
      type: AnalyticsEventType.action,
      name: name,
      occurredAt: DateTime.utc(2026),
      anonymousId: 'anon-1',
      sessionId: 'session-1',
    );

    expect(mapper.eventName(event: named('first_open')), 'app_first_open');
    expect(
      mapper.eventName(event: named('session_start')),
      'app_session_start',
    );
    expect(mapper.eventName(event: named('app_update')), 'app_app_update');
    expect(mapper.eventName(event: named('todo_create')), 'todo_create');
  });

  test('leaves room for the metadata keys within Firebase\'s 25 limit', () {
    final event = AnalyticsEvent(
      id: 'e1',
      type: AnalyticsEventType.action,
      name: 'many',
      occurredAt: DateTime.utc(2026),
      anonymousId: 'anon-1',
      sessionId: 'session-1',
      correlationId: 'e1',
      parameters: {for (var i = 0; i < 25; i++) 'p$i': i},
    );

    expect(mapper.parameters(event: event), hasLength(25));
    expect(FirebaseAnalyticsEventMapper.maxEventParameters, 21);
  });
}
