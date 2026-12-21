import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';

class RideDayHeader extends StatelessWidget {
  const RideDayHeader({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      SaddleSpacing.xs,
      SaddleSpacing.md,
      SaddleSpacing.xs,
      SaddleSpacing.sm,
    ),
    child: Semantics(
      header: true,
      child: Text(
        label,
        style: SaddleType.of(context).callout.copyWith(
          color: SaddleColors.of(context).inkSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}
