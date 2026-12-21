import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/router/app_router.gr.dart';
import '../../bloc/dashboard_bloc.dart';

abstract final class DashboardSettingsLink {
  static Future<void> open(BuildContext context) async {
    final bloc = context.read<DashboardBloc>();
    await context.router.root.push(const VehicleSettingsRoute());
    if (!bloc.isClosed) {
      bloc.add(const DashboardStarted());
    }
  }
}
