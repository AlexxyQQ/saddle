import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/services/logger/data/app_logger.dart';
import '../../domain/entities/parked_spot.dart';

abstract final class ParkedSpotMaps {
  static List<Uri> links({
    required ParkedSpot spot,
    required TargetPlatform platform,
  }) {
    final point = '${spot.latitude},${spot.longitude}';
    return [
      if (platform == TargetPlatform.iOS)
        Uri(
          scheme: 'comgooglemaps',
          queryParameters: {'q': point, 'center': point, 'zoom': '17'},
        ),
      Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': point,
      }),
    ];
  }

  static Future<bool> open({
    required ParkedSpot spot,
    required TargetPlatform platform,
  }) async {
    for (final link in links(spot: spot, platform: platform)) {
      try {
        if (await launchUrl(link, mode: LaunchMode.externalApplication)) {
          return true;
        }
      } on Object catch (error, stack) {
        AppLogger.debug('Maps link not opened: $link ($error)\n$stack');
      }
    }
    return false;
  }
}
