import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../features/care/presentation/bloc/care_bloc.dart';
import 'care_summary_card.dart';

class CareSummarySlot extends StatelessWidget {
  const CareSummarySlot({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => context.read<GetIt>()<CareBloc>()..add(const CareStarted()),
    child: const CareSummaryCard(),
  );
}
