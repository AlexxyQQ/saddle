import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../features/analytics/presentation/bloc/missed_ride_bloc.dart';
import 'missed_ride_card.dart';

class MissedRideSlot extends StatelessWidget {
  const MissedRideSlot({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        context.read<GetIt>()<MissedRideBloc>()..add(const MissedRideStarted()),
    child: const MissedRideCard(),
  );
}
