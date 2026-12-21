import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../enums/ride_map_credit.dart';

class RideMapAttribution extends StatelessWidget {
  const RideMapAttribution({super.key});

  static const double backgroundAlpha = 0.85;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final style = SaddleType.of(context).caption.copyWith(color: c.ink);
    return Align(
      alignment: Alignment.bottomRight,
      child: ColoredBox(
        color: c.surface.withValues(alpha: backgroundAlpha),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: SaddleSpacing.xs),
          child: Wrap(
            key: const Key('ride_map_attribution'),
            spacing: SaddleSpacing.xs,
            alignment: WrapAlignment.end,
            children: [
              for (final credit in RideMapCredit.values)
                Semantics(
                  identifier: 'ride_map_credit_${credit.name}',
                  link: true,
                  child: GestureDetector(
                    key: Key('ride_map_credit_${credit.name}'),
                    onTap: () => unawaited(credit.open()),
                    child: Text(credit.label, style: style),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
