import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../../core/generic/presentation/bloc/paged_list_bloc.dart';
import '../../bloc/ride_actions_bloc.dart';
import '../../bloc/ride_history_bloc.dart';
import '../screens/ride_history_screen.dart';

@RoutePage()
class AnalyticsWrapper extends StatelessWidget implements AutoRouteWrapper {
  const AnalyticsWrapper({super.key});

  @override
  Widget build(BuildContext context) => const RideHistoryScreen();

  @override
  Widget wrappedRoute(BuildContext context) {
    final locator = context.read<GetIt>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => locator<RideHistoryBloc>()
            ..add(const PagedListStarted())
            ..add(const RideHistoryWatched()),
        ),
        BlocProvider(
          create: (_) =>
              locator<RideActionsBloc>()..add(const RideActionsStarted()),
        ),
      ],
      child: this,
    );
  }
}
