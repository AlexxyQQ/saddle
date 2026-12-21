import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';

class CareHero extends StatelessWidget {
  const CareHero({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: SaddleSpacing.sectionGap),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: SaddleSpacing.md,
      children: children,
    ),
  );
}
