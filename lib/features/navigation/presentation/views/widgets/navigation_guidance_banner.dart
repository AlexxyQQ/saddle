import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../../../dashboard/presentation/enums/maneuver_content.dart';
import '../../../domain/entities/guidance_snapshot.dart';
import '../../formatters/navigation_format.dart';

class NavigationGuidanceBanner extends StatelessWidget {
  const NavigationGuidanceBanner({required this.guidance, super.key});

  static const double iconSize = 40;

  final GuidanceSnapshot guidance;

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final step = guidance.step;
    if (step == null) {
      return const SizedBox.shrink();
    }
    final t = SaddleType.of(context);
    final c = SaddleColors.of(context);
    return Semantics(
      identifier: 'navigation_banner',
      liveRegion: true,
      container: true,
      child: SaddleCard(
        key: const Key('navigation_banner'),
        padding: SaddleSpacing.cardInsetsCompact,
        child: Row(
          spacing: SaddleSpacing.md,
          children: [
            ExcludeSemantics(
              child: Icon(step.maneuver.icon, size: iconSize, color: c.accent),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    NavigationFormat.distance(meters: step.distanceToTurnM),
                    style: t.title1,
                  ),
                  Text(
                    step.instruction.isEmpty
                        ? step.maneuver.title
                        : step.instruction,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.callout.copyWith(color: c.inkSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
