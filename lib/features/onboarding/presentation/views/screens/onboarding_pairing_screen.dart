import 'dart:async';
import 'dart:math' as math;

import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/router/app_router.gr.dart';
import '../../../../../app/theme/onboarding_dark_theme.dart';
import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/pairing/onboarding_pairing_bloc.dart';
import '../widgets/pairing/widgets_exports.dart';
import '../widgets/shared/widgets_exports.dart';

class OnboardingPairingScreen extends StatelessWidget {
  const OnboardingPairingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OnboardingPairingBloc, OnboardingPairingState>(
      listenWhen: (previous, current) =>
          !previous.isCompleted && current.isCompleted,
      listener: (context, state) =>
          unawaited(context.router.root.replaceAll([const DashboardRoute()])),
      builder: (context, state) {
        final canGoBack = state.canGoBack;
        return OnboardingDarkTheme(
          child: Builder(
            builder: (context) => PopScope<Object?>(
              canPop: canGoBack,
              child: Scaffold(
                body: CustomPaint(
                  painter: SonarBackdropPainter(
                    colors: SaddleColors.of(context),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IgnorePointer(
                                ignoring: !canGoBack,
                                child: Opacity(
                                  opacity: canGoBack ? 1 : .45,
                                  child: OnboardingBackButton(
                                    identifier: 'onboarding_pairing_back',
                                    semanticLabel: LocaleKeys
                                        .features_onboarding_pairing_backLabel
                                        .tr(),
                                    onPressed: () => unawaited(
                                      context.router.canPop()
                                          ? context.router.maybePop()
                                          : context.router.replace(
                                              const OnboardingPermissionsRoute(),
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                              const OnboardingStepIndicator(currentStep: 3),
                            ],
                          ),
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final diameter = math.min(
                                  288.0,
                                  math.min(
                                    constraints.maxWidth,
                                    constraints.maxHeight * .44,
                                  ),
                                );
                                return SingleChildScrollView(
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: constraints.maxHeight,
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        const SizedBox.shrink(),
                                        Center(
                                          child: SizedBox.square(
                                            dimension: diameter,
                                            child: PairingRadar(
                                              state: state,
                                              onConnect: () => context
                                                  .read<OnboardingPairingBloc>()
                                                  .add(
                                                    const PairingConnectRequested(),
                                                  ),
                                            ),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 12,
                                            bottom: 32,
                                          ),
                                          child: PairingDetails(state: state),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
