import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/cluster_control_cubit.dart';

class VehicleBrightnessTile extends StatefulWidget {
  const VehicleBrightnessTile({super.key});

  static const String sliderId = 'vehicle_brightness_slider';
  static const String cutoffOnId = 'vehicle_cutoff_on';
  static const String cutoffOffId = 'vehicle_cutoff_off';

  @override
  State<VehicleBrightnessTile> createState() => _VehicleBrightnessTileState();
}

class _VehicleBrightnessTileState extends State<VehicleBrightnessTile> {
  double? _dragging;

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return BlocBuilder<ClusterControlCubit, ClusterControlState>(
      builder: (context, state) {
        if (!state.brightnessVisible) {
          return const SizedBox.shrink();
        }
        final cubit = context.read<ClusterControlCubit>();
        final colors = SaddleColors.of(context);
        final type = SaddleType.of(context);
        final value = (_dragging ?? state.level.toDouble()).round();
        final cutoffEnabled = state.canChangeCutoff;
        return SaddleSection(
          title: LocaleKeys.features_clusterControl_title.tr(),
          overline: LocaleKeys.features_clusterControl_experimental.tr(),
          child: SaddleCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: SaddleSpacing.md,
              children: [
                Text(
                  LocaleKeys.features_clusterControl_cutoff.tr(),
                  style: type.bodyStrong.copyWith(color: colors.ink),
                ),
                Wrap(
                  spacing: SaddleSpacing.sm,
                  runSpacing: SaddleSpacing.sm,
                  children: [
                    Semantics(
                      identifier: VehicleBrightnessTile.cutoffOnId,
                      child: SaddleChip(
                        key: const Key(VehicleBrightnessTile.cutoffOnId),
                        label: LocaleKeys.features_clusterControl_cutoffOn.tr(),
                        selected: state.cutoffChosen && state.turnSignalCutoff,
                        onSelected: cutoffEnabled
                            ? (_) => unawaited(
                                cubit.setTurnSignalCutoff(enabled: true),
                              )
                            : null,
                      ),
                    ),
                    Semantics(
                      identifier: VehicleBrightnessTile.cutoffOffId,
                      child: SaddleChip(
                        key: const Key(VehicleBrightnessTile.cutoffOffId),
                        label: LocaleKeys.features_clusterControl_cutoffOff
                            .tr(),
                        selected: state.cutoffChosen && !state.turnSignalCutoff,
                        onSelected: cutoffEnabled
                            ? (_) => unawaited(
                                cubit.setTurnSignalCutoff(enabled: false),
                              )
                            : null,
                      ),
                    ),
                  ],
                ),
                Text(
                  LocaleKeys.features_clusterControl_brightness.tr(),
                  style: type.bodyStrong.copyWith(color: colors.ink),
                ),
                Semantics(
                  identifier: VehicleBrightnessTile.sliderId,
                  child: Slider(
                    key: const Key(VehicleBrightnessTile.sliderId),
                    min: state.levelMin,
                    max: state.levelMax,
                    divisions: state.levelDivisions,
                    value: value.toDouble(),
                    label: state.levelText(value: value),
                    semanticFormatterCallback: (_) =>
                        state.levelText(value: value),
                    onChanged: state.canChangeLevel
                        ? (next) => setState(() => _dragging = next)
                        : null,
                    onChangeEnd: state.canChangeLevel
                        ? (next) {
                            setState(() => _dragging = null);
                            unawaited(cubit.setBrightness(level: next.round()));
                          }
                        : null,
                  ),
                ),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    state.brightnessHint,
                    style: type.callout.copyWith(
                      color: state.failure == null
                          ? colors.inkSecondary
                          : colors.danger,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
