import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../features/app_settings/presentation/bloc/locale_cubit.dart';

class GlobalBlocProvider extends StatelessWidget {
  const GlobalBlocProvider({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => BlocProvider<LocaleCubit>(
    create: (_) => context.read<GetIt>()<LocaleCubit>(param1: context.locale),
    child: child,
  );
}
