import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../bloc/permissions/onboarding_permissions_bloc.dart';
import '../screens/onboarding_permissions_screen.dart';

@RoutePage()
class OnboardingPermissionsWrapper extends StatelessWidget
    implements AutoRouteWrapper {
  const OnboardingPermissionsWrapper({super.key});

  @override
  Widget build(BuildContext context) => const OnboardingPermissionsScreen();

  @override
  Widget wrappedRoute(BuildContext context) {
    return BlocProvider<OnboardingPermissionsBloc>(
      create: (_) =>
          context.read<GetIt>()<OnboardingPermissionsBloc>()
            ..add(const OnboardingPermissionsStarted()),
      child: this,
    );
  }
}
