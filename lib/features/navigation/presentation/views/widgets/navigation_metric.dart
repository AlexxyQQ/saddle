import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';

class NavigationMetric extends StatelessWidget {
  const NavigationMetric({required this.value, this.caption, super.key});

  final String value;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final t = SaddleType.of(context);
    final c = SaddleColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value, style: t.title2.copyWith(color: c.ink)),
        if (caption case final caption?)
          Text(caption, style: t.caption.copyWith(color: c.inkSecondary)),
      ],
    );
  }
}
