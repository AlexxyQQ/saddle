import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../features/ride_assist/presentation/bloc/caller_sharing_cubit.dart';
import '../../features/ride_assist/presentation/views/widgets/widgets_exports.dart';

class CallerSharingSlot extends StatelessWidget {
  const CallerSharingSlot({super.key});

  @override
  Widget build(BuildContext context) =>
      Theme.of(context).platform == TargetPlatform.iOS
      ? BlocProvider(
          create: (_) => context.read<GetIt>()<CallerSharingCubit>()..start(),
          child: const CallerSharingTile(),
        )
      : const SizedBox.shrink();
}
