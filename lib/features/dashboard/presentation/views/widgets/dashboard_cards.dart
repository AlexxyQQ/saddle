import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/parked_spot.dart';
import '../../bloc/dashboard_state.dart';
import '../../helpers/parked_spot_maps.dart';
import 'dashboard_card.dart';
import 'dashboard_range_card.dart';

class DashboardCards extends StatelessWidget {
  const DashboardCards({required this.state, this.care, super.key});
  final DashboardState state;
  final Widget? care;

  @override
  Widget build(BuildContext context) {
    final cards = [
      DashboardCard.metric(
        label: LocaleKeys.features_dashboard_mileage.tr(),
        text: state.mileage,
        live: state.telemetry?.averageEconomyKmpl,
        format: (value) => LocaleKeys.features_dashboard_economy.tr(
          args: [state.number.format(value)],
        ),
        highlight: true,
      ),
      if (!state.showsRangeHero) DashboardRangeCard(state: state),
      DashboardCard(
        label: LocaleKeys.features_dashboard_lastParked.tr(),
        value: state.age,
        icon: Icons.location_on_outlined,
        detail: state.place,
        onTap: switch (state.parked) {
          final spot? => () => unawaited(_openParked(context, spot)),
          null => null,
        },
      ),
      ?care,
    ];
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth / MediaQuery.textScalerOf(context).scale(1) < 235) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: SaddleSpacing.md,
            children: cards,
          );
        }
        return Column(
          spacing: SaddleSpacing.md,
          children: [
            for (var offset = 0; offset < cards.length; offset += 2)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: SaddleSpacing.md,
                  children: [
                    for (final card in cards.skip(offset).take(2))
                      Expanded(child: card),
                    if (offset + 1 == cards.length) const Spacer(),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _openParked(BuildContext context, ParkedSpot spot) async {
    final opened = await ParkedSpotMaps.open(
      spot: spot,
      platform: Theme.of(context).platform,
    );
    if (!opened && context.mounted) {
      SaddleToast.show(
        context,
        message: LocaleKeys.features_dashboard_openMapsFailed.tr(),
        tone: SaddleTone.danger,
      );
    }
  }
}
