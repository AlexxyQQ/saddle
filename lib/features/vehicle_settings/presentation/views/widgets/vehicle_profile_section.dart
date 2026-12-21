import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';

class VehicleProfileSection extends StatelessWidget {
  const VehicleProfileSection({
    required this.title,
    required this.children,
    super.key,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SaddleSection(
    title: title,
    bottomGap: SaddleSpacing.lg,
    child: SaddleCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: SaddleSpacing.md,
        children: children,
      ),
    ),
  );
}
