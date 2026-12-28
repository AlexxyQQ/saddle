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

  static final List<Future<bool>> _inFlight = [];

  static Future<bool> initialize({
    required FirebaseOptions Function() options,
  }) {
    if (isReady) {
      return Future<bool>.value(true);
    }
    if (_inFlight.isNotEmpty) {
      return _inFlight.first;
    }
    final future = _initialize(options: options).whenComplete(_inFlight.clear);
    _inFlight.add(future);
    return future;
  }

  static Future<bool> _initialize({
    required FirebaseOptions Function() options,
  }) async {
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
