import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:injectable/injectable.dart';

import '../../../firebase/firebase_setup.dart';
import '../../../logger/data/app_logger.dart';
import '../../domain/analytics_destination.dart';
import '../../domain/analytics_event.dart';
import '../../domain/enums/analytics_event_type.dart';
import 'firebase_analytics_event_mapper.dart';

@lazySingleton
class FirebaseAnalyticsDestination implements IAnalyticsDestination {
  FirebaseAnalyticsDestination({required FirebaseAnalyticsEventMapper mapper})
    : _mapper = mapper;

  static const String destinationId = 'firebase';

  final FirebaseAnalyticsEventMapper _mapper;
  String? _userId;

  FirebaseAnalytics get _analytics => FirebaseAnalytics.instance;

  @override
  String get id => destinationId;

  @override
  Future<void> setUserId({required String? userId}) async {
    _userId = userId;
    if (!FirebaseSetup.isReady) {
      return;
    }
    await _analytics.setUserId(id: userId);
  }

  @override
  Future<void> send({required List<AnalyticsEvent> events}) async {
    if (!FirebaseSetup.isReady) {
      return;
    }
    var skipped = 0;
    for (final event in events) {
      if (event.userId != _userId) {
        skipped++;
        continue;
      }
      final parameters = _mapper.parameters(event: event);
      if (event.type == AnalyticsEventType.screen) {
        await _analytics.logScreenView(
          screenName: parameters['screen_name'] as String?,
          parameters: parameters,
        );
      } else {
        await _analytics.logEvent(
          name: _mapper.eventName(event: event),
          parameters: parameters,
        );
      }
    }
    if (skipped > 0) {
      AppLogger.warning(
        'Dropped $skipped events queued under another user',
        name: 'FirebaseAnalytics',
      );
    }
  }
}
