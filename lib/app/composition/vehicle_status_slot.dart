import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../config/constants/gen/locale_keys.g.dart';
import '../../features/dashboard/presentation/views/widgets/widgets_exports.dart';
import '../../features/vehicle_status/domain/enums/status_view.dart';
import '../../features/vehicle_status/presentation/bloc/vehicle_status_bloc.dart';
import '../../features/vehicle_status/presentation/enums/status_view_content.dart';
import '../router/app_router.gr.dart';

class VehicleStatusSlot extends StatelessWidget {
  const VehicleStatusSlot({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        context.read<GetIt>()<VehicleStatusBloc>()
          ..add(const VehicleStatusStarted()),
    child: BlocSelector<VehicleStatusBloc, VehicleStatusState, StatusView?>(
      selector: (state) => state.view,
      builder: (context, view) {
        Localizations.localeOf(context);
        return Semantics(
          identifier: 'dashboard_vehicle_status',
          button: true,
          child: DashboardCard(
            key: const Key('dashboard_vehicle_status'),
            label: LocaleKeys.features_vehicleStatus_cardTitle.tr(),
            value: '',
            icon: view?.icon ?? Icons.sensors_rounded,
            highlight: view?.isLive ?? false,
            detail:
                view?.cardSummary ??
                LocaleKeys.features_vehicleStatus_cardOffline.tr(),
            onTap: () => context.router.push(const VehicleStatusRoute()),
          ),
        );
      },
    ),
  );
}
