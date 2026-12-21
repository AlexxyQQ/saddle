import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';

class AnalyticsSection extends StatelessWidget {
  const AnalyticsSection({
    required this.title,
    required this.child,
    this.trailing,
    this.padding = SaddleSpacing.cardInsets,
    super.key,
  });

  final String title;
  final Widget child;

  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final card = SaddleCard(padding: padding, child: child);
    final action = trailing;
    if (action == null) {
      return SaddleSection(title: title, bottomGap: 0, child: card);
    }
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title, style: t.headline.copyWith(color: c.ink)),
              ),
            ),
            action,
          ],
        ),
        const SizedBox(height: SaddleSpacing.md),
        card,
      ],
    );
  }
}
