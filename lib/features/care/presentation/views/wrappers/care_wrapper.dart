import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../bloc/care_bloc.dart';
import '../screens/care_screen.dart';

@RoutePage()
class CareWrapper extends StatelessWidget implements AutoRouteWrapper {
  const CareWrapper({super.key});

  @override
  Widget build(BuildContext context) => const CareScreen();

  @override
  Widget wrappedRoute(BuildContext context) => BlocProvider(
    create: (_) => context.read<GetIt>()<CareBloc>()..add(const CareStarted()),
    child: this,
  );
}
