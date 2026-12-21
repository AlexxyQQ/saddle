import 'package:auto_route/auto_route.dart';

import '../../../../app/router/app_router.gr.dart';

abstract final class VehicleSettingsRoutes {
  static const path = '/vehicle-settings';
  static final route = AutoRoute(page: VehicleSettingsRoute.page, path: path);
}
