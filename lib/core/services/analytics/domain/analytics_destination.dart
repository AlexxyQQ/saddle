import 'analytics_event.dart';

abstract interface class IAnalyticsDestination {
  String get id;

  Future<void> setUserId({required String? userId});

  Future<void> send({required List<AnalyticsEvent> events});
}
