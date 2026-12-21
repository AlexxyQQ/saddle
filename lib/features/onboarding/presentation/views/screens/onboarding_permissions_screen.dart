import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/router/app_router.gr.dart';
import '../../../../../app/theme/onboarding_dark_theme.dart';
import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../bloc/permissions/onboarding_permissions_bloc.dart';
import '../widgets/permissions/widgets_exports.dart';
import '../widgets/shared/widgets_exports.dart';

class OnboardingPermissionsScreen extends StatefulWidget {
  const OnboardingPermissionsScreen({super.key});

  static const double panelMaxHeightFactor = 0.56;

  @override
  State<OnboardingPermissionsScreen> createState() =>
      _OnboardingPermissionsScreenState();
}

class _OnboardingPermissionsScreenState
    extends State<OnboardingPermissionsScreen>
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
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<OnboardingPermissionsBloc>().add(
        const OnboardingPermissionsRefreshed(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<OnboardingPermissionsBloc>();
    return OnboardingDarkTheme(
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            const OnboardingBackdrop(horizonFraction: 0.32),
            SafeArea(
              child: BlocBuilder<OnboardingPermissionsBloc, OnboardingPermissionsState>(
                builder: (context, state) => LayoutBuilder(
                  builder: (context, constraints) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, space) => Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  top: 0,
                                  bottom: -space.maxHeight * 0.08,
                                  child: ClusterCockpit(
                                    state: state,
                                    onPermissionTapped: state.isBusy
                                        ? null
                                        : (permission) => bloc.add(
                                            OnboardingPermissionRequested(
                                              permission: permission,
                                            ),
                                          ),
                                  ),
                                ),
                                Align(
                                  alignment: Alignment.topCenter,
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      24,
                                      12,
                                      24,
                                      0,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        OnboardingBackButton(
                                          identifier:
                                              'onboarding_permissions_back',
                                          semanticLabel: LocaleKeys
                                              .features_onboarding_permissions_backLabel
                                              .tr(),
                                          onPressed: () => unawaited(
                                            context.router.canPop()
                                                ? context.router.maybePop()
                                                : context.router.replace(
                                                    const OnboardingLaunchRoute(),
                                                  ),
                                          ),
                                        ),
                                        const OnboardingStepIndicator(
                                          currentStep: 2,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight:
                                constraints.maxHeight *
                                OnboardingPermissionsScreen
                                    .panelMaxHeightFactor,
                          ),
                          child: SingleChildScrollView(
                            child: PermissionsPanel(
                              state: state,
                              onPermissionRequested: (permission) => bloc.add(
                                OnboardingPermissionRequested(
                                  permission: permission,
                                ),
                              ),
                            ),
                          ),
                        ),
                        PermissionsCta(
                          state: state,
                          onAllRequested: () => bloc.add(
                            const OnboardingPermissionsAllRequested(),
                          ),
                          onContinue: () => unawaited(
                            context.router.push(const OnboardingPairingRoute()),
                          ),
                          onRetry: () =>
                              bloc.add(const OnboardingPermissionsStarted()),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            const Positioned.fill(child: PermissionsEntryVeil()),
          ],
        ),
      ),
    );
  }
}
