import 'package:flutter/material.dart';

import '../../../bloc/permissions/onboarding_permissions_bloc.dart';
import '../../../enums/permissions_cta_action.dart';
import '../shared/widgets_exports.dart';

class PermissionsCta extends StatelessWidget {
  const PermissionsCta({
    required this.state,
    required this.onAllRequested,
    required this.onContinue,
    required this.onRetry,
    super.key,
  });

  final OnboardingPermissionsState state;
  final VoidCallback onAllRequested;
  final VoidCallback onContinue;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final action = state.ctaAction;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: OnboardingPillButton(
        identifier: state.ctaIdentifier,
        label: state.ctaLabel,
        icon: action.icon,
        onPressed: switch (action) {
          PermissionsCtaAction.retry => onRetry,
          PermissionsCtaAction.waiting => null,
          PermissionsCtaAction.requestAll => onAllRequested,
          PermissionsCtaAction.proceed => onContinue,
        },
      ),
    );
  }
}
