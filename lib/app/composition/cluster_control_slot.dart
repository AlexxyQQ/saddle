import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../features/vehicle_settings/presentation/bloc/cluster_control_cubit.dart';
import '../../features/vehicle_settings/presentation/views/widgets/cluster_control_widgets.dart';

class ClusterControlSlot extends StatelessWidget {
  const ClusterControlSlot({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => context.read<GetIt>()<ClusterControlCubit>()..start(),
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [FindVehicleButton(), VehicleBrightnessTile()],
    ),
  );
}
