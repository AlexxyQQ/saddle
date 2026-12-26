import 'package:auto_route/auto_route.dart';

import '../../../../app/router/app_router.gr.dart';

abstract final class NavigationRoutes {
  static const String path = '/navigation';

  static final route = AutoRoute(page: NavigationRoute.page, path: path);
}
