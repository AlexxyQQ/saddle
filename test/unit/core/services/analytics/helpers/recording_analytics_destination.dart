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

  final List<String?> userIds = [];

  List<AnalyticsEvent> get events => [for (final b in batches) ...b];

  @override
  Future<void> setUserId({required String? userId}) async =>
      userIds.add(userId);

  @override
  Future<void> send({required List<AnalyticsEvent> events}) async {
    attempts++;
    await beforeSend?.call();
    if (failing) {
      throw StateError('destination down');
    }
    batches.add(events);
  }
}
