import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';

class DashboardCardSkeleton extends StatelessWidget {
  const DashboardCardSkeleton({
    required this.label,
    required this.detail,
    super.key,
  });

  final String label;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    return SaddleCard(
      child: Row(
        children: [
          const SaddleSkeleton.block(width: 40, height: 40),
          const SizedBox(width: SaddleSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: t.bodyStrong.copyWith(color: c.ink)),
                const SizedBox(height: SaddleSpacing.xxs),
                Text(detail, style: t.footnote.copyWith(color: c.inkSecondary)),
              ],
            ),
          ),
          const SizedBox(width: SaddleSpacing.md),
          const SaddleSkeleton.line(width: 56, height: 20),
        ],
      ),
    );
  }
}
