import 'package:url_launcher/url_launcher.dart';

import '../../../../core/services/logger/data/app_logger.dart';

abstract final class CrashCall {
  static Future<bool> dial({required String number}) async {
    try {
      return await launchUrl(Uri(scheme: 'tel', path: number));
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Could not open the dialler',
        error: error,
        stackTrace: stack,
        name: 'CrashAlert',
      );
      return false;
    }
  }
}
