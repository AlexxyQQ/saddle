import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/ride_turn.dart';
import '../../formatters/ride_format.dart';
import 'analytics_section.dart';

class RideTurnsCard extends StatelessWidget {
  const RideTurnsCard({required this.turns, required this.locale, super.key});

  final List<RideTurn> turns;
  final String locale;

  @override
  Widget build(BuildContext context) => AnalyticsSection(
    key: const Key('ride_turns'),
    title: LocaleKeys.features_analytics_turns.tr(),
    padding: const EdgeInsets.all(SaddleSpacing.xs),
    child: Column(
      children: [
        for (final turn in turns)
          SaddleListTile(
            icon: Icons.turn_right_rounded,
            title: turn.instruction,
            subtitle:
                '${DateFormat.jm(locale).format(DateTime.fromMillisecondsSinceEpoch(turn.t))}'
                ' · '
                '${RideFormat.km(value: turn.distanceLeftM / 1000, locale: locale)}',
          ),
      ],
    ),
  );
}
