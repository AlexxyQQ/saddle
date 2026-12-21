import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/dashboard_state.dart';
import 'dashboard_fuel_gauge.dart';
import 'dashboard_settings_link.dart';

class DashboardHeader extends StatelessWidget {
  const DashboardHeader({required this.state, super.key});
  final DashboardState state;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                identifier: 'dashboard_title',
                header: true,
                child: Text(
                  state.title,
                  key: const Key('dashboard_title'),
                  style: t.title1.copyWith(color: c.ink),
                ),
              ),
              Text(
                state.odometerLabel,
                style: t.callout.copyWith(color: c.inkSecondary),
              ),
              if (state.lastKnownLabel case final label?)
                Text(
                  label,
                  key: const Key('dashboard_last_known'),
                  style: t.footnote.copyWith(color: c.inkTertiary),
                ),
            ],
          ),
        ),
        const SizedBox(width: SaddleSpacing.md),
        Semantics(
          label: state.fuelLabel,
          excludeSemantics: true,
          child: DashboardFuelGauge(
            bars: state.fuelBars,
            total: state.fuelGaugeBars,
            empty: state.isFuelEmpty,
          ),
        ),
        const SizedBox(width: SaddleSpacing.xs),
        Semantics(
          identifier: 'dashboard_settings',
          container: true,
          child: SaddleIconButton(
            key: const Key('dashboard_settings'),
            semanticLabel: LocaleKeys.features_vehicleSettings_open.tr(),
            variant: SaddleIconButtonVariant.plain,
            icon: Icons.tune,
            onPressed: () => unawaited(DashboardSettingsLink.open(context)),
          ),
        ),
      ],
    );
  }
}
