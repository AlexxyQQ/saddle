import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../../core/presentation/design/design.dart';
import '../../../../../permission/domain/enums/app_permission.dart';
import '../../../bloc/permissions/onboarding_permissions_bloc.dart';
import 'cluster_dock.dart';

class PermissionsPanel extends StatelessWidget {
  const PermissionsPanel({
    required this.state,
    required this.onPermissionRequested,
    super.key,
  });

  final OnboardingPermissionsState state;
  final ValueChanged<AppPermission> onPermissionRequested;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    Localizations.localeOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              '${LocaleKeys.features_onboarding_permissions_titleLine1.tr()}\n'
              '${LocaleKeys.features_onboarding_permissions_titleLine2.tr()}',
              style: t.title1.copyWith(color: c.ink),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  state.statusMessage,
                  key: const Key('onboarding_permissions_status'),
                  style: t.body.copyWith(color: c.inkSecondary),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (state.showInitialLoader)
            SizedBox(
              height: 48,
              child: Center(
                child: SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(
                    key: const Key('onboarding_permissions_loading'),
                    strokeWidth: 2,
                    semanticsLabel: LocaleKeys
                        .features_onboarding_permissions_loading
                        .tr(),
                  ),
                ),
              ),
            )
          else if (!state.showBlockingError)
            ClusterDock(
              state: state,
              onPermissionTapped: state.isBusy ? null : onPermissionRequested,
            ),
        ],
      ),
    );
  }
}
