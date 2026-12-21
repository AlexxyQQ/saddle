import 'queued_analytics_event.dart';

abstract interface class IAnalyticsQueueStore {
  Future<List<QueuedAnalyticsEvent>> load();

  Future<void> save({required QueuedAnalyticsEvent entry});

  Future<void> remove({required String eventId});
}
