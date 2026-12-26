import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../bloc/vehicle_status_bloc.dart';
import '../screens/vehicle_status_screen.dart';

@RoutePage()
class VehicleStatusWrapper extends StatelessWidget implements AutoRouteWrapper {
  const VehicleStatusWrapper({super.key});

  @override
  Widget build(BuildContext context) => const VehicleStatusScreen();

  @override
  Widget wrappedRoute(BuildContext context) => BlocProvider(
    create: (_) =>
        context.read<GetIt>()<VehicleStatusBloc>()
          ..add(const VehicleStatusStarted()),
    child: this,
  );
}
