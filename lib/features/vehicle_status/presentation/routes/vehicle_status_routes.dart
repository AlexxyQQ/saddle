import 'package:auto_route/auto_route.dart';

import '../../../../app/router/app_router.gr.dart';

abstract final class VehicleStatusRoutes {
  static const String path = '/vehicle-status';

  static final route = AutoRoute(page: VehicleStatusRoute.page, path: path);
}
