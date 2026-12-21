import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../config/constants/gen/locale_keys.g.dart';
import '../../core/presentation/design/design.dart';
import '../../features/permission/domain/enums/app_permission.dart';
import '../../features/permission/presentation/bloc/permission_bloc.dart';
import '../../features/permission/presentation/enums/permission_content.dart';

class VehicleSearchAccess extends StatefulWidget {
  const VehicleSearchAccess({super.key});

  static const List<AppPermission> permissions = [
    AppPermission.notification,
    AppPermission.background,
  ];

  @override
  State<VehicleSearchAccess> createState() => _VehicleSearchAccessState();
}

class _VehicleSearchAccessState extends State<VehicleSearchAccess>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      return;
    }
    final bloc = context.read<PermissionBloc>();
    for (final permission in VehicleSearchAccess.permissions) {
      bloc.add(PermissionChecked(permission));
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return BlocBuilder<PermissionBloc, PermissionState>(
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final permission in VehicleSearchAccess.permissions)
            if (state.needsAction(permission))
              Semantics(
                identifier: 'vehicle_search_${permission.name}',
                button: true,
                child: SaddleListTile(
                  key: Key('vehicle_search_${permission.name}'),
                  icon: permission.icon,
                  tone: SaddleTone.neutral,
                  title: switch (permission) {
                    AppPermission.background =>
                      LocaleKeys.features_vehicleSearch_battery.tr(),
                    _ => LocaleKeys.features_vehicleSearch_notifications.tr(),
                  },
                  subtitle: switch (permission) {
                    AppPermission.background =>
                      LocaleKeys.features_vehicleSearch_batteryHint.tr(),
                    _ =>
                      LocaleKeys.features_vehicleSearch_notificationsHint.tr(),
                  },
                  value: LocaleKeys.features_vehicleSearch_allow.tr(),
                  showChevron: true,
                  onTap: state.isRequesting(permission)
                      ? null
                      : () => context.read<PermissionBloc>().add(
                          PermissionRequested(permission),
                        ),
                ),
              ),
        ],
      ),
    );
  }
}
