import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../../app/router/app_router.gr.dart';
import '../../../../../config/constants/gen/assets.gen.dart';
import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/presentation/presentation_exports.dart';

import '../../../../../core/services/notification/domain/notification_launch.dart';
import '../../../../app_settings/domain/usecases/get_app_preferences_use_case.dart';

@RoutePage()
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_navigate()));
  }

  Future<void> _navigate() async {
    if (!mounted) {
      return;
    }
    final router = context.router;
    final splash = RouteData.of(context);
    if (router.currentChild != splash) {
      router.removeRoute(splash);
      return;
    }
    final locator = context.read<GetIt?>();
    final onboarded =
        locator != null && locator.isRegistered<GetAppPreferencesUseCase>()
        ? locator<GetAppPreferencesUseCase>()().hasOnboarded
        : null;
    await router.replaceAll([
      onboarded == true ? const DashboardRoute() : const OnboardingRoute(),
    ]);

    if (onboarded == true &&
        locator != null &&
        locator.isRegistered<INotificationLaunch>()) {
      unawaited(locator<INotificationLaunch>().openPendingLaunchDestination());
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    return Scaffold(
      body: AppContent(
        alignment: Alignment.center,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(SaddleSpacing.screenGutter),
          child: Entrance(
            offset: 0,
            startScale: 0.96,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  identifier: 'splash_logo',
                  image: true,
                  label: LocaleKeys.features_splash_logoLabel.tr(),
                  excludeSemantics: true,
                  child: Image.asset(
                    Assets.images.logo.path,
                    key: const Key('splash_logo'),
                    width: 120,
                    height: 120,
                  ),
                ),
                const SizedBox(height: SaddleSpacing.xxl),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    LocaleKeys.features_splash_loading.tr(),
                    textAlign: TextAlign.center,
                    style: t.callout.copyWith(color: c.inkSecondary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
