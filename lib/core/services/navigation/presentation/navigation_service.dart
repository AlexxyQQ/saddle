import 'package:auto_route/auto_route.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class NavigationService {
  NavigationService({required RootStackRouter router}) : _router = router;

  final RootStackRouter _router;

  String? _pendingPath;

  bool get hasPendingPath => _pendingPath != null;

  Future<void> navigateToPath({
    required String path,
    OnNavigationFailure? onFailure,
  }) async {
    try {
      await _router.navigatePath(path, onFailure: onFailure);
    } catch (_) {
      _pendingPath = path;
      rethrow;
    }
    _pendingPath = null;
  }

  Future<void> openPendingPath() async {
    final path = _pendingPath;
    if (path != null) {
      await navigateToPath(path: path);
    }
  }
}
