import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../../domain/enums/crash_phase.dart';
import '../../bloc/crash_countdown_cubit.dart';
import 'crash_countdown_view.dart';
import 'crash_result_view.dart';

class CrashAlertOverlay extends StatelessWidget {
  const CrashAlertOverlay({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => context.read<GetIt>()<CrashCountdownCubit>()..start(),
    child: Stack(
      fit: StackFit.expand,
      children: [
        child,
        BlocBuilder<CrashCountdownCubit, CrashCountdownState>(
          builder: (context, state) {
            if (!state.visible) {
              return const SizedBox.shrink();
            }
            return Positioned.fill(
              child: Material(
                key: const Key('crash_alert_overlay'),
                color: SaddleColors.of(context).canvas,
                child: SafeArea(
                  child: state.phase == CrashPhase.counting
                      ? CrashCountdownView(state: state)
                      : CrashResultView(status: state.status),
                ),
              ),
            );
          },
        ),
      ],
    ),
  );
}
