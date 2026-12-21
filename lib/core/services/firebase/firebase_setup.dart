import 'package:firebase_core/firebase_core.dart';

import '../logger/data/app_logger.dart';

abstract final class FirebaseSetup {
  static const String placeholderPrefix = 'YOUR_';

  static bool get isReady {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static bool isPlaceholder({required FirebaseOptions options}) => [
    options.apiKey,
    options.appId,
    options.projectId,
    options.messagingSenderId,
  ].any((value) => value.isEmpty || value.startsWith(placeholderPrefix));

  static Future<bool> initialize({
    required FirebaseOptions Function() options,
  }) async {
    if (isReady) {
      return true;
    }
    try {
      final resolved = options();
      if (isPlaceholder(options: resolved)) {
        AppLogger.warning(
          'Firebase skipped: placeholder config. Run flutterfire configure.',
          name: 'Firebase',
        );
        return false;
      }
      await Firebase.initializeApp(options: resolved);
      return true;
    } catch (error) {
      AppLogger.warning(
        'Firebase initialization failed (${error.runtimeType})',
        name: 'Firebase',
      );
      return false;
    }
  }
}
