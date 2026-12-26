import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../features/crash_alert/presentation/bloc/crash_alert_cubit.dart';
import '../../features/crash_alert/presentation/views/widgets/widgets_exports.dart';
import '../../features/permission/presentation/bloc/permission_bloc.dart';
import 'crash_alert_access.dart';

class CrashAlertSlot extends StatelessWidget {
  const CrashAlertSlot({super.key});

  @override
  Widget build(BuildContext context) {
    final locator = context.read<GetIt>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => locator<CrashAlertCubit>()..start()),
        BlocProvider(
          create: (_) {
            final bloc = locator<PermissionBloc>();
            for (final permission in CrashAlertAccess.permissions) {
              bloc.add(PermissionChecked(permission));
            }
            return bloc;
          },
        ),
      ],
      child: const CrashAlertCard(extras: [CrashAlertAccess()]),
    );
  }
}
