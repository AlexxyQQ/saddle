import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../app/router/app_router.gr.dart';
import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';

class CareGuidePrompt extends StatelessWidget {
  const CareGuidePrompt({super.key});

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    return KeyedSubtree(
      key: const Key('care_guide_prompt'),
      child: SaddleCard(
        tone: SaddleTone.accent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: SaddleSpacing.sm,
          children: [
            Text(
              LocaleKeys.features_care_guide_promptTitle.tr(),
              style: t.bodyStrong.copyWith(color: c.ink),
            ),
            Text(
              LocaleKeys.features_care_guide_promptBody.tr(),
              style: t.callout.copyWith(color: c.inkSecondary),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Semantics(
                identifier: 'care_guide_prompt_action',
                child: SaddleButton(
                  key: const Key('care_guide_prompt_action'),
                  variant: SaddleButtonVariant.tonal,
                  size: SaddleButtonSize.compact,
                  label: LocaleKeys.features_care_guide_promptAction.tr(),
                  icon: Icons.garage_outlined,
                  onPressed: () => unawaited(
                    context.router.root.push(const VehicleSettingsRoute()),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
