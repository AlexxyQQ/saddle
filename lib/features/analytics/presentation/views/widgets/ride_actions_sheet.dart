import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/ride_actions_bloc.dart';

class RideActionsSheet extends StatelessWidget {
  const RideActionsSheet({super.key});

  void _run(BuildContext context, RideActionsEvent event) {
    final bloc = context.read<RideActionsBloc>();
    Navigator.of(context).pop();
    bloc.add(event);
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<RideActionsBloc, RideActionsState>(
    builder: (context, state) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        SaddleSpacing.sm,
        0,
        SaddleSpacing.sm,
        SaddleSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            identifier: 'ride_actions_record',
            child: SaddleListTile(
              key: const Key('ride_actions_record'),
              icon: Icons.fiber_manual_record_outlined,
              tone: SaddleTone.danger,
              title: LocaleKeys.features_analytics_recordRides.tr(),
              subtitle: LocaleKeys.features_analytics_recordRidesHint.tr(),
              trailing: SaddleSwitch(
                value: state.recordRides,
                onChanged: (value) => context.read<RideActionsBloc>().add(
                  RideActionsRecordRidesChanged(value),
                ),
                semanticLabel: LocaleKeys.features_analytics_recordRides.tr(),
              ),
              onTap: () => context.read<RideActionsBloc>().add(
                RideActionsRecordRidesChanged(!state.recordRides),
              ),
            ),
          ),
          const SaddleDivider(inset: SaddleSpacing.lg),
          Semantics(
            identifier: 'ride_actions_export',
            child: SaddleListTile(
              key: const Key('ride_actions_export'),
              icon: Icons.ios_share_rounded,
              title: LocaleKeys.features_analytics_export.tr(),
              onTap: state.exporting
                  ? null
                  : () => _run(context, const RideActionsExportRequested()),
            ),
          ),
          const SaddleDivider(inset: SaddleSpacing.lg),
          Semantics(
            identifier: 'ride_actions_samples',
            child: SaddleListTile(
              key: const Key('ride_actions_samples'),
              icon: state.hasSamples
                  ? Icons.delete_sweep_outlined
                  : Icons.science_outlined,
              tone: state.hasSamples ? SaddleTone.danger : SaddleTone.accent,
              title: state.hasSamples
                  ? LocaleKeys.features_analytics_removeSamples.tr()
                  : LocaleKeys.features_analytics_addSamples.tr(),
              onTap: () => _run(
                context,
                state.hasSamples
                    ? const RideActionsSamplesRemoved()
                    : const RideActionsSamplesAdded(),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
