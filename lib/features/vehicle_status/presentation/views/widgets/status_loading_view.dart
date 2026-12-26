import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';

class StatusLoadingView extends StatelessWidget {
  const StatusLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return Semantics(
      label: LocaleKeys.features_vehicleStatus_title.tr(),
      liveRegion: true,
      child: const ExcludeSemantics(
        child: SingleChildScrollView(
          key: Key('vehicle_status_loading'),
          padding: EdgeInsets.all(SaddleSpacing.screenGutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: SaddleSpacing.lg,
            children: [
              SaddleSkeleton.line(width: 140, height: 24),
              SaddleSkeleton.block(height: 156, radius: SaddleRadii.lg),
              SaddleSkeleton.block(height: 132, radius: SaddleRadii.lg),
              SaddleSkeleton.block(height: 112, radius: SaddleRadii.lg),
            ],
          ),
        ),
      ),
    );
  }
}
