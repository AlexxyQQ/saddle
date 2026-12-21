import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';

class RideStatTrailing extends StatelessWidget {
  const RideStatTrailing({required this.label, required this.value, super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = SaddleColors.of(context);
    final type = SaddleType.of(context);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          label.toUpperCase(),
          style: type.overline.copyWith(color: colors.inkTertiary),
        ),
        Text(
          value,
          style: type.numeric.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
