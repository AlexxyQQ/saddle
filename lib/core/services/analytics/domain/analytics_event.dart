import 'package:equatable/equatable.dart';

import 'enums/analytics_event_type.dart';

final class AnalyticsEvent extends Equatable {
  const AnalyticsEvent({
    required this.id,
    required this.type,
    required this.name,
    required this.occurredAt,
    required this.anonymousId,
    required this.sessionId,
    this.userId,
    this.correlationId,
    this.parameters = const {},
  });

  final String id;
  final AnalyticsEventType type;

  final String name;

  final DateTime occurredAt;

  final String anonymousId;

  final String sessionId;

  final String? userId;

  final String? correlationId;
  final Map<String, Object> parameters;

  @override
  List<Object?> get props => [
    id,
    type,
    name,
    occurredAt,
    anonymousId,
    sessionId,
    userId,
    correlationId,
    parameters,
  ];

  @override
  String toString() => 'AnalyticsEvent(${type.name}: $name)';
}
