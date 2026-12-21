import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../permission/domain/enums/app_permission.dart';
import '../../../bloc/permissions/onboarding_permissions_bloc.dart';
import 'cluster_dock_button.dart';
import 'cluster_geometry.dart';

class ClusterDock extends StatelessWidget {
  const ClusterDock({
    required this.state,
    required this.onPermissionTapped,
    super.key,
  });

  final OnboardingPermissionsState state;
  final ValueChanged<AppPermission>? onPermissionTapped;

  @override
  Widget build(BuildContext context) {
    const order = OnboardingPermissionsState.clusterOrder;
    final onTapped = onPermissionTapped;
    final buttons = [
      for (final permission in order)
        ClusterDockButton(
          permission: permission,
          item: state.itemFor(permission: permission),
          onPressed: onTapped == null ? null : () => onTapped(permission),
        ),
    ];
    return Semantics(
      container: true,
      label: LocaleKeys.features_onboarding_permissions_dockLabel.tr(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >=
              order.length * ClusterDockButton.targetSize) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: buttons,
            );
          }
          const columns = ClusterGeometry.columns;
          return Column(
            children: [
              for (var start = 0; start < buttons.length; start += columns)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ...buttons.sublist(
                      start,
                      math.min(start + columns, buttons.length),
                    ),
                    for (var gap = buttons.length; gap < start + columns; gap++)
                      const SizedBox.square(
                        dimension: ClusterDockButton.targetSize,
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}
