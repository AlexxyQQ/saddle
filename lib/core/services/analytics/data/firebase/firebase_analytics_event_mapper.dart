import 'package:injectable/injectable.dart';

import '../../domain/analytics_event.dart';

@lazySingleton
class FirebaseAnalyticsEventMapper {
  const FirebaseAnalyticsEventMapper();

  static const int maxEventParameters = 21;
  static const int maxNameLength = 40;

  static const Set<String> reservedNames = {
    'ad_activeview',
    'ad_click',
    'ad_exposure',
    'ad_impression',
    'ad_query',
    'ad_reward',
    'adunit_exposure',
    'app_background',
    'app_clear_data',
    'app_exception',
    'app_remove',
    'app_store_refund',
    'app_store_subscription_cancel',
    'app_store_subscription_convert',
    'app_store_subscription_renew',
    'app_update',
    'app_upgrade',
    'dynamic_link_app_open',
    'dynamic_link_first_open',
    'error',
    'firebase_campaign',
    'firebase_in_app_message_action',
    'firebase_in_app_message_dismiss',
    'firebase_in_app_message_impression',
    'first_open',
    'first_visit',
    'in_app_purchase',
    'notification_dismiss',
    'notification_foreground',
    'notification_open',
    'notification_receive',
    'os_update',
    'session_start',
    'user_engagement',
  };

  String eventName({required AnalyticsEvent event}) {
    if (!reservedNames.contains(event.name)) {
      return event.name;
    }
    final renamed = 'app_${event.name}';
    return renamed.length <= maxNameLength
        ? renamed
        : renamed.substring(0, maxNameLength);
  }

  Map<String, Object> parameters({required AnalyticsEvent event}) => {
    for (final entry in event.parameters.entries.take(maxEventParameters))
      entry.key: switch (entry.value) {
        final bool value => value ? 1 : 0,
        final Object value => value,
      },
    'event_id': event.id,
    'occurred_at': event.occurredAt.toUtc().toIso8601String(),
    'session_id': event.sessionId,
    'correlation_id': ?event.correlationId,
  };
}
