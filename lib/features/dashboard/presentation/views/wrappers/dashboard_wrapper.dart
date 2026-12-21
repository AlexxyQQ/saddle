import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import '../../bloc/dashboard_bloc.dart';
import '../../bloc/dashboard_navigation_cubit.dart';
import '../../bloc/dashboard_weather_cubit.dart';
import '../widgets/widgets_exports.dart';

@RoutePage()
class DashboardWrapper extends StatelessWidget implements AutoRouteWrapper {
  const DashboardWrapper({super.key});
  @override
  Widget build(BuildContext context) => const DashboardShell();
  @override
  Widget wrappedRoute(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) =>
            context.read<GetIt>()<DashboardBloc>()
              ..add(const DashboardStarted()),
      ),
      BlocProvider(
        create: (_) {
          final weather = context.read<GetIt>()<DashboardWeatherCubit>();
          unawaited(weather.load());
          return weather;
        },
      ),
      BlocProvider(
        create: (_) {
          final navigation = context.read<GetIt>()<DashboardNavigationCubit>();
          unawaited(navigation.watch());
          return navigation;
        },
      ),
    ],
    child: this,
  );
}
