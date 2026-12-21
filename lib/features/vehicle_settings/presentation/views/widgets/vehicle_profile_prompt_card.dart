import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/garage_bloc.dart';
import 'vehicle_profile_sheet.dart';

class VehicleProfilePromptCard extends StatelessWidget {
  const VehicleProfilePromptCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    return BlocBuilder<GarageBloc, GarageState>(
      buildWhen: (previous, current) =>
          previous.selectedBike != current.selectedBike,
      builder: (context, state) {
        final bike = state.selectedBike;
        if (bike == null || !state.needsDetails(bike: bike)) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: SaddleSpacing.sectionGap),
          child: Semantics(
            identifier: 'vehicle_profile_prompt',
            container: true,
            child: SaddleCard(
              key: const Key('vehicle_profile_prompt'),
              tone: SaddleTone.warning,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: SaddleSpacing.md,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: SaddleSpacing.md,
                    children: [
                      Icon(Icons.speed_rounded, color: c.warning),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              LocaleKeys
                                  .features_vehicleSettings_profile_promptTitle
                                  .tr(),
                              style: t.bodyStrong.copyWith(color: c.ink),
                            ),
                            Text(
                              LocaleKeys
                                  .features_vehicleSettings_profile_promptMessage
                                  .tr(),
                              style: t.footnote.copyWith(color: c.inkSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Semantics(
                      identifier: 'vehicle_profile_prompt_action',
                      container: true,
                      child: SaddleButton(
                        key: const Key('vehicle_profile_prompt_action'),
                        size: SaddleButtonSize.compact,
                        label: LocaleKeys
                            .features_vehicleSettings_profile_promptAction
                            .tr(),
                        onPressed: () => unawaited(
                          VehicleProfileSheet.show(
                            context: context,
                            bike: bike,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
