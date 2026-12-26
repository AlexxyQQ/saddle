import 'package:auto_route/auto_route.dart';
import 'package:injectable/injectable.dart';

import '../../features/analytics/presentation/routes/analytics_routes.dart';
import '../../features/care/presentation/routes/care_routes.dart';
import '../../features/dashboard/presentation/routes/dashboard_routes.dart';
import '../../features/navigation/presentation/routes/navigation_routes.dart';
import '../../features/onboarding/presentation/routes/onboarding_routes.dart';

import '../../features/permission/presentation/routes/permission_routes.dart';

import '../../features/splash/presentation/routes/splash_routes.dart';
import '../../features/vehicle_settings/presentation/routes/vehicle_settings_routes.dart';
import '../../features/vehicle_status/presentation/routes/vehicle_status_routes.dart';

export 'app_router.gr.dart';

@Singleton(as: RootStackRouter)
@AutoRouterConfig(replaceInRouteName: 'Page|Screen|Wrapper,Route')
class AppRouter extends RootStackRouter {
  @override
  RouteType get defaultRouteType => const RouteType.material();

  @override
  List<AutoRoute> get routes => <AutoRoute>[
    SplashRoutes.route,
    DashboardRoutes.route(tabs: [AnalyticsRoutes.route, CareRoutes.route]),
    ...AnalyticsRoutes.rideRoutes(
      listPath: '${DashboardRoutes.path}/${AnalyticsRoutes.path}',
    ),
    NavigationRoutes.route,
    VehicleSettingsRoutes.route,
    VehicleStatusRoutes.route,
    OnboardingRoutes.route,

    PermissionRoutes.route,
  ];
}
