import 'package:saddle/core/services/analytics/domain/analytics_destination.dart';
import 'package:saddle/core/services/analytics/domain/analytics_event.dart';

class RecordingAnalyticsDestination implements IAnalyticsDestination {
  RecordingAnalyticsDestination({this.id = 'recording'});

  @override
  final String id;

  final List<List<AnalyticsEvent>> batches = [];
  bool failing = false;
  int attempts = 0;
  Future<void> Function()? beforeSend;
  Exception? Function(List<AnalyticsEvent> batch)? failWith;
  Future<void> Function()? onSetUserId;

  final List<String?> userIds = [];
  final List<String> log = [];

  List<AnalyticsEvent> get events => [for (final b in batches) ...b];

  @override
  Future<void> setUserId({required String? userId}) async {
    await onSetUserId?.call();
    userIds.add(userId);
    log.add('user:$userId');
  }

  @override
  Future<void> send({required List<AnalyticsEvent> events}) async {
    attempts++;
    await beforeSend?.call();
    if (failing) {
      throw StateError('destination down');
    }
    final error = failWith?.call(events);
    if (error != null) {
      throw error;
    }
    batches.add(events);
    log.add('send:${events.map((e) => e.name).join(',')}');
  }
}
