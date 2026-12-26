import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/cluster_control_cubit.dart';

class FindVehicleButton extends StatelessWidget {
  const FindVehicleButton({super.key});

  static const String buttonId = 'find_vehicle_button';

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return BlocBuilder<ClusterControlCubit, ClusterControlState>(
      builder: (context, state) {
        if (!state.findVisible) {
          return const SizedBox.shrink();
        }
        final failed = state.failure != null;
        return Padding(
          padding: const EdgeInsets.only(bottom: SaddleSpacing.sectionGap),
          child: SaddleCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: SaddleSpacing.md,
              children: [
                Semantics(
                  identifier: buttonId,
                  child: SaddleButton(
                    key: const Key(buttonId),
                    label: LocaleKeys.features_clusterControl_find.tr(),
                    icon: Icons.notifications_active_outlined,
                    variant: SaddleButtonVariant.tonal,
                    expand: true,
                    loading: state.finding,
                    onPressed: state.canFind
                        ? () {
                            unawaited(Haptics.play(SaddleHaptic.selection));
                            unawaited(
                              context.read<ClusterControlCubit>().findMe(),
                            );
                          }
                        : null,
                  ),
                ),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    state.findHint,
                    key: const Key('find_vehicle_hint'),
                    style: SaddleType.of(context).callout.copyWith(
                      color: failed
                          ? SaddleColors.of(context).danger
                          : SaddleColors.of(context).inkSecondary,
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
