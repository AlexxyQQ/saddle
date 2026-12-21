import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import '../../../../../app/router/app_router.gr.dart';
import '../../../../../app/theme/onboarding_dark_theme.dart';
import '../widgets/launch/widgets_exports.dart';

@RoutePage()
class OnboardingLaunchScreen extends StatelessWidget {
  const OnboardingLaunchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return OnboardingDarkTheme(
      child: Scaffold(
        body: OnboardingLaunchView(
          onLaunched: () =>
              context.router.push<void>(const OnboardingPermissionsRoute()),
        ),
      ),
    );
  }
}
