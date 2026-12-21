import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/app/router/app_router.dart';
import 'package:saddle/config/constants/paths/app_path.dart';
import 'package:saddle/core/services/navigation/presentation/navigation_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppRouter router;
  late NavigationService navigation;

  setUp(() {
    router = AppRouter();
    navigation = NavigationService(router: router);
  });

  test('opens an app path', () async {
    await navigation.navigateToPath(path: AppPaths.dashboard);

    expect(router.topRoute.name, DashboardRoute.name);
  });

  test('navigating to the same path reuses its stack entry', () async {
    await navigation.navigateToPath(path: AppPaths.dashboard);
    await navigation.navigateToPath(path: AppPaths.dashboard);

    expect(router.stack, hasLength(1));
    expect(router.topRoute.name, DashboardRoute.name);
  });
}
