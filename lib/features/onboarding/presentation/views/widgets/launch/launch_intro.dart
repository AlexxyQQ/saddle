import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../../core/presentation/design/design.dart';
import 'launch_vehicle.dart';

class LaunchIntro extends StatelessWidget {
  const LaunchIntro({super.key});
  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final style = t.display.copyWith(color: c.ink);
    final radius = BorderRadius.circular(32);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          LocaleKeys.features_onboarding_launch_headlineLine1.tr(),
          style: style,
        ),
        Wrap(
          spacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              LocaleKeys.features_onboarding_launch_headlineLine2.tr(),
              style: style,
            ),
            Container(
              width: 64,
              height: 36,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: c.glassBorder),
                gradient: LinearGradient(colors: [c.surface, c.canvas]),
              ),
              child: const FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: 100,
                  height: 56,
                  child: LaunchVehicle(turns: 0),
                ),
              ),
            ),
          ],
        ),
        Text(
          LocaleKeys.features_onboarding_launch_headlineLine3.tr(),
          style: style,
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Text(
            LocaleKeys.features_onboarding_launch_subtitle.tr(),
            style: t.body.copyWith(color: c.inkSecondary),
          ),
        ),
      ],
    );
  }
}
