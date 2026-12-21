import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../bloc/pairing/onboarding_pairing_bloc.dart';
import '../screens/onboarding_pairing_screen.dart';

@RoutePage()
class OnboardingPairingWrapper extends StatelessWidget
    implements AutoRouteWrapper {
  const OnboardingPairingWrapper({super.key});

  @override
  Widget build(BuildContext context) => const OnboardingPairingScreen();

  @override
  Widget wrappedRoute(BuildContext context) {
    return BlocProvider<OnboardingPairingBloc>(
      create: (_) =>
          context.read<GetIt>()<OnboardingPairingBloc>()
            ..add(const PairingStarted()),
      child: this,
    );
  }
}
