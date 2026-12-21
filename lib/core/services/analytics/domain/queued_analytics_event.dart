import 'package:equatable/equatable.dart';

import 'analytics_event.dart';

final class QueuedAnalyticsEvent extends Equatable {
  const QueuedAnalyticsEvent({
    required this.event,
    required this.pendingDestinations,
    this.attempts = 0,
  });

  final AnalyticsEvent event;

  final Set<String> pendingDestinations;

  final int attempts;

  bool get isDelivered => pendingDestinations.isEmpty;

  QueuedAnalyticsEvent copyWith({
    Set<String>? pendingDestinations,
    int? attempts,
  }) => QueuedAnalyticsEvent(
    event: event,
    pendingDestinations: pendingDestinations ?? this.pendingDestinations,
    attempts: attempts ?? this.attempts,
  );

  @override
  List<Object?> get props => [event, pendingDestinations, attempts];
}
