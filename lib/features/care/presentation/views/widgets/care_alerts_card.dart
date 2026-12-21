import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/care_settings.dart';
import '../../bloc/care_bloc.dart';
import 'care_toggle_row.dart';

class CareAlertsCard extends StatelessWidget {
  const CareAlertsCard({required this.state, super.key});

  final CareState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<CareBloc>();
    final settings = state.settings;
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    void change(CareSettings next) {
      unawaited(Haptics.play(SaddleHaptic.selection));
      bloc.add(CareSettingsChanged(next));
    }

    return SaddleSection(
      title: LocaleKeys.features_care_alertsTitle.tr(),
      child: SaddleCard(
        tone: SaddleTone.accent,
        padding: const EdgeInsets.symmetric(vertical: SaddleSpacing.sm),
        child: Column(
          children: [
            if (!state.ev) ...[
              CareToggleRow(
                id: 'care_refuel_switch',
                title: LocaleKeys.features_care_refuelDetect.tr(),
                subtitle: LocaleKeys.features_care_refuelDetectHint.tr(),
                value: settings.refuelDetect,
                onChanged: (value) =>
                    change(settings.copyWith(refuelDetect: value)),
              ),
              CareToggleRow(
                id: 'care_low_fuel_switch',
                title: LocaleKeys.features_care_lowFuel.tr(),
                subtitle: LocaleKeys.features_care_lowFuelHint.tr(),
                value: settings.lowFuelAlert,
                onChanged: (value) =>
                    change(settings.copyWith(lowFuelAlert: value)),
              ),
              if (settings.lowFuelAlert)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SaddleSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        state.lowFuelText,
                        style: t.numeric.copyWith(color: c.inkSecondary),
                      ),
                      Semantics(
                        identifier: 'care_low_fuel_slider',
                        child: Slider(
                          key: const Key('care_low_fuel_slider'),
                          label: state.lowFuelText,
                          value: settings.clampedLowFuelKm.toDouble(),
                          min: CareSettings.minLowFuelKm.toDouble(),
                          max: CareSettings.maxLowFuelKm.toDouble(),
                          divisions:
                              (CareSettings.maxLowFuelKm -
                                  CareSettings.minLowFuelKm) ~/
                              5,
                          onChanged: (value) => bloc.add(
                            CareSettingsChanged(
                              settings.copyWith(lowFuelKm: value.round()),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            CareToggleRow(
              id: 'care_reminders_switch',
              title: LocaleKeys.features_care_reminders.tr(),
              subtitle: LocaleKeys.features_care_remindersHint.tr(),
              value: settings.reminders,
              onChanged: (value) => change(settings.copyWith(reminders: value)),
            ),
          ],
        ),
      ),
    );
  }
}
