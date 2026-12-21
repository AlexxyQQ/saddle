import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../features/permission/presentation/bloc/permission_bloc.dart';
import '../../features/vehicle_search/presentation/bloc/vehicle_search_cubit.dart';
import '../../features/vehicle_search/presentation/views/widgets/widgets_exports.dart';
import 'vehicle_search_access.dart';

class VehicleSearchSlot extends StatelessWidget {
  const VehicleSearchSlot({super.key});

  @override
  Widget build(BuildContext context) {
    final locator = context.read<GetIt>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => locator<VehicleSearchCubit>()..start()),
        BlocProvider(
          create: (_) {
            final bloc = locator<PermissionBloc>();
            for (final permission in VehicleSearchAccess.permissions) {
              bloc.add(PermissionChecked(permission));
            }
            return bloc;
          },
        ),
      ],
      child: const VehicleSearchCard(extras: [VehicleSearchAccess()]),
    );
  }
}
