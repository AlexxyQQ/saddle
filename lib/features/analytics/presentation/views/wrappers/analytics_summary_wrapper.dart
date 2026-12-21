import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../bloc/analytics_bloc.dart';
import '../screens/analytics_screen.dart';

@RoutePage()
class AnalyticsSummaryWrapper extends StatelessWidget
    implements AutoRouteWrapper {
  const AnalyticsSummaryWrapper({super.key});

  @override
  Widget build(BuildContext context) => const AnalyticsScreen();

  @override
  Widget wrappedRoute(BuildContext context) => BlocProvider(
    create: (_) =>
        context.read<GetIt>()<AnalyticsBloc>()..add(const AnalyticsStarted()),
    child: this,
  );
}
