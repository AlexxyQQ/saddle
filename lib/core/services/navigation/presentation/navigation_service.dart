import 'package:auto_route/auto_route.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class NavigationService {
  const NavigationService({required RootStackRouter router}) : _router = router;

  final RootStackRouter _router;

  Future<void> navigateToPath({
    required String path,
    OnNavigationFailure? onFailure,
  }) => _router.navigatePath(path, onFailure: onFailure);
}
