import 'package:auto_route/auto_route.dart';

import '../../../../app/router/app_router.gr.dart';

abstract final class AnalyticsRoutes {
  static const String path = 'analytics';
  static const String statsPath = '/analytics/summary';
  static const String detailPath = '/rides/:id';

  static final route = AutoRoute(page: AnalyticsRoute.page, path: path);

  static List<AutoRoute> rideRoutes({required String listPath}) => [
    RedirectRoute(path: '/$path', redirectTo: listPath),
    RedirectRoute(path: '/rides', redirectTo: listPath),
    AutoRoute(page: AnalyticsSummaryRoute.page, path: statsPath),
    AutoRoute(page: RideDetailRoute.page, path: detailPath),
  ];
}
