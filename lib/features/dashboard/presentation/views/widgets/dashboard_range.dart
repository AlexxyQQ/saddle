import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../bloc/dashboard_state.dart';
import '../../enums/dashboard_status_content.dart';
import 'dashboard_range_prompt.dart';
import 'dashboard_range_readout.dart';

class DashboardRange extends StatelessWidget {
  const DashboardRange({required this.state, super.key});
  final DashboardState state;

  @override
  Widget build(BuildContext context) {
    final reading = state.status.connected ? state.shownRange : null;
    final setup = state.status.connected && state.needsRangeSetup;
    final (kind, child) = switch ((reading, setup)) {
      (final current?, _) => (
        1,
        Padding(
          padding: const EdgeInsets.only(top: SaddleSpacing.sm),
          child: DashboardRangeReadout(reading: current, number: state.number),
        ),
      ),
      (_, true) => (
        2,
        const Padding(
          padding: EdgeInsets.only(top: SaddleSpacing.sm),
          child: DashboardRangePrompt(),
        ),
      ),
      _ => (0, const SizedBox(width: double.infinity)),
    };
    return AnimatedSize(
      duration: SaddleMotion.duration(context, SaddleMotion.standard),
      curve: SaddleMotion.emphasizedCurve,
      alignment: Alignment.topCenter,
      child: SaddleAsyncSwitcher(stateKey: kind, child: child),
    );
  }
}
