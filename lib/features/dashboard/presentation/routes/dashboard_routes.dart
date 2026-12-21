import 'package:auto_route/auto_route.dart';

import '../../../../app/router/app_router.gr.dart';
import '../../../../config/constants/paths/app_path.dart';

abstract final class DashboardRoutes {
  static const path = AppPaths.dashboard;

  static AutoRoute route({required List<AutoRoute> tabs}) => AutoRoute(
    page: DashboardRoute.page,
    path: path,
    children: [
      AutoRoute(page: DashboardHomeRoute.page, path: '', initial: true),
      ...tabs,
    ],
  );
}
