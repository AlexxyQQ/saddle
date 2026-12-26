import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../features/navigation/presentation/bloc/navigation_card_cubit.dart';
import 'navigation_card.dart';

class NavigationSlot extends StatelessWidget {
  const NavigationSlot({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => context.read<GetIt>()<NavigationCardCubit>()..watch(),
    child: const NavigationCard(),
  );
}
