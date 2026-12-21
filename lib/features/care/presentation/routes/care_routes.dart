import 'package:auto_route/auto_route.dart';

import '../../../../app/router/app_router.gr.dart';

abstract final class CareRoutes {
  static const String path = 'care';

  static final route = AutoRoute(page: CareRoute.page, path: path);
}
