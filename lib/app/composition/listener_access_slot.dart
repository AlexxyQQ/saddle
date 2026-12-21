import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../features/permission/presentation/bloc/permission_bloc.dart';
import 'listener_access_card.dart';

class ListenerAccessSlot extends StatelessWidget {
  const ListenerAccessSlot({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        context.read<GetIt>()<PermissionBloc>()
          ..add(const PermissionChecked(ListenerAccessCard.permission)),
    child: const ListenerAccessCard(),
  );
}
