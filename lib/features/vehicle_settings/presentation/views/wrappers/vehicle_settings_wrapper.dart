import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../bloc/drive_backup_cubit.dart';
import '../../bloc/garage_bloc.dart';
import '../../bloc/local_backup_cubit.dart';
import '../../bloc/vehicle_settings_bloc.dart';
import '../screens/vehicle_settings_screen.dart';
import '../widgets/widgets_exports.dart';

@RoutePage()
class VehicleSettingsWrapper extends StatelessWidget
    implements AutoRouteWrapper {
  const VehicleSettingsWrapper({super.key});

  @override
  Widget build(BuildContext context) => VehicleSettingsScreen(
    backup: MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => context.read<GetIt>()<LocalBackupCubit>()),
        BlocProvider(create: (_) => context.read<GetIt>()<DriveBackupCubit>()),
      ],
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: SaddleSpacing.lg,
        children: [LocalBackupCard(), DriveBackupCard()],
      ),
    ),
  );

  @override
  Widget wrappedRoute(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) =>
            context.read<GetIt>()<VehicleSettingsBloc>()
              ..add(const VehicleSettingsStarted()),
      ),
      BlocProvider(
        create: (_) =>
            context.read<GetIt>()<GarageBloc>()..add(const GarageStarted()),
      ),
    ],
    child: this,
  );
}
