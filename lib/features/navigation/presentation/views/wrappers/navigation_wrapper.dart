import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../../core/presentation/map/bloc/ride_basemap_cubit.dart';
import '../../bloc/navigation_bloc.dart';
import '../screens/navigation_screen.dart';

@RoutePage()
class NavigationWrapper extends StatelessWidget implements AutoRouteWrapper {
  const NavigationWrapper({super.key});

  @override
  Widget build(BuildContext context) => const NavigationScreen();

  @override
  Widget wrappedRoute(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) =>
            context.read<GetIt>()<NavigationBloc>()
              ..add(const NavigationStarted()),
      ),
      BlocProvider(
        create: (_) {
          final basemap = context.read<GetIt>()<RideBasemapCubit>();
          unawaited(basemap.load());
          return basemap;
        },
      ),
    ],
    child: this,
  );
}
