import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';

class AnalyticsLoading extends StatelessWidget {
  const AnalyticsLoading({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: LocaleKeys.features_analytics_loading.tr(),
    liveRegion: true,
    child: const Padding(
      padding: EdgeInsets.fromLTRB(
        SaddleSpacing.screenGutter,
        SaddleSpacing.sm,
        SaddleSpacing.screenGutter,
        SaddleSpacing.xxxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: SaddleSpacing.md,
        children: [
          SaddleSkeleton.block(height: 48),
          Row(
            spacing: SaddleSpacing.sm,
            children: [
              Expanded(child: SaddleSkeleton.block()),
              Expanded(child: SaddleSkeleton.block()),
            ],
          ),
          Row(
            spacing: SaddleSpacing.sm,
            children: [
              Expanded(child: SaddleSkeleton.block()),
              Expanded(child: SaddleSkeleton.block()),
            ],
          ),
          SaddleSkeleton.block(height: 200, radius: SaddleRadii.lg),
        ],
      ),
    ),
  );
}
