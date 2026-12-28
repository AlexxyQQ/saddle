import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/services/analytics/domain/analytics_service.dart';
import 'package:saddle/core/services/analytics/presentation/analytics_lifecycle_observer.dart';

class _MockAnalytics extends Mock implements IAnalyticsService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockAnalytics analytics;
  late AnalyticsLifecycleObserver observer;

  setUp(() {
    analytics = _MockAnalytics();
    when(analytics.flush).thenAnswer((_) async {});
    observer = AnalyticsLifecycleObserver(analytics: analytics);
  });

  tearDown(() => observer.dispose());

  test('flushes when the app is backgrounded, hidden or detached', () {
    observer
      ..didChangeAppLifecycleState(AppLifecycleState.paused)
      ..didChangeAppLifecycleState(AppLifecycleState.hidden)
      ..didChangeAppLifecycleState(AppLifecycleState.detached);

    verify(analytics.flush).called(3);
  });

  test('does not flush for resumed or inactive', () {
    observer
      ..didChangeAppLifecycleState(AppLifecycleState.resumed)
      ..didChangeAppLifecycleState(AppLifecycleState.inactive);

    verifyNever(analytics.flush);
  });

  test('install is idempotent and registers once with the binding', () {
    observer
      ..install()
      ..install();
    WidgetsBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.paused,
    );

    verify(analytics.flush).called(1);
  });

  test('dispose unregisters the observer and can run twice', () {
    observer
      ..install()
      ..dispose()
      ..dispose();
    WidgetsBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.paused,
    );

    verifyNever(analytics.flush);
  });
}
