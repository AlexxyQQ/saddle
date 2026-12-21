import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';

class VehicleSettingsSkeleton extends StatelessWidget {
  const VehicleSettingsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: SaddleSpacing.screenGutter),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: SaddleSpacing.md,
      children: [
        SaddleSkeleton.block(height: 160, radius: SaddleRadii.lg),
        SaddleSkeleton.block(height: 120, radius: SaddleRadii.lg),
        SaddleSkeleton.block(height: 72, radius: SaddleRadii.lg),
        SaddleSkeleton.block(height: 72, radius: SaddleRadii.lg),
      ],
    ),
  );
}
