import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../enums/navigation_credit.dart';

class NavigationCredits extends StatelessWidget {
  const NavigationCredits({super.key});

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final style = SaddleType.of(context).caption.copyWith(color: c.inkTertiary);
    return Wrap(
      key: const Key('navigation_credits'),
      spacing: SaddleSpacing.md,
      runSpacing: SaddleSpacing.xs,
      children: [
        for (final credit in NavigationCredit.values)
          Semantics(
            identifier: 'navigation_credit_${credit.name}',
            link: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: SaddleSpacing.minTouchTarget,
              ),
              child: GestureDetector(
                key: Key('navigation_credit_${credit.name}'),
                behavior: HitTestBehavior.opaque,
                onTap: () => unawaited(credit.open()),
                child: Align(
                  widthFactor: 1,
                  child: Text(credit.text, style: style),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
