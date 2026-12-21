import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../../../config/constants/paths/app_path.dart';

@lazySingleton
class NotificationRouteAllowlist {
  NotificationRouteAllowlist() : routes = defaultRoutes;

  @visibleForTesting
  const NotificationRouteAllowlist.custom(this.routes);

  static const Map<String, String> defaultRoutes = {'home': AppPaths.dashboard};

  static const List<String> payloadKeys = ['type', 'route'];

  final Map<String, String> routes;

  String? resolve(Map<String, dynamic> payload) {
    for (final key in payloadKeys) {
      final value = payload[key];
      if (value is String) {
        final path = routes[value];
        if (path != null) {
          return path;
        }
      }
    }
    return null;
  }

  bool hasRoutingKey(Map<String, dynamic> payload) =>
      payloadKeys.any((key) => payload[key] is String);
}
