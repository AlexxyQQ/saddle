import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../../core/presentation/map/bloc/ride_basemap_cubit.dart';
import '../../bloc/ride_detail_bloc.dart';
import '../screens/ride_detail_screen.dart';

@RoutePage()
class RideDetailWrapper extends StatelessWidget implements AutoRouteWrapper {
  const RideDetailWrapper({@PathParam('id') required this.id, super.key});

  final int id;

  @override
  Widget build(BuildContext context) => const RideDetailScreen();

  @override
  Widget wrappedRoute(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) =>
            context.read<GetIt>()<RideDetailBloc>()..add(RideDetailStarted(id)),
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
