import 'package:auto_route/auto_route.dart';

import '../../../../app/router/app_router.gr.dart';

abstract final class OnboardingRoutes {
  static const String path = '/onboarding';
  static const String permissionsPath = 'permissions';
  static const String pairingPath = 'pairing';

  static final route = AutoRoute(
    page: OnboardingRoute.page,
    path: path,
    children: [
      AutoRoute(page: OnboardingLaunchRoute.page, initial: true),
      AutoRoute(page: OnboardingPermissionsRoute.page, path: permissionsPath),
      AutoRoute(page: OnboardingPairingRoute.page, path: pairingPath),
    ],
  );
}
