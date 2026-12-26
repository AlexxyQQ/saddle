import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../../domain/enums/status_view.dart';
import '../../enums/status_view_content.dart';

class StatusViewBanner extends StatelessWidget {
  const StatusViewBanner({required this.view, super.key});

  final StatusView view;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final message = view.message;
    final badge = SaddleStatusBadge(
      label: view.title,
      tone: view.tone,
      icon: view.icon,
      dot: view.isLive,
      pulse: view.isLive,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: SaddleSpacing.lg),
      child: Semantics(
        identifier: 'vehicle_status_banner',
        container: true,
        child: KeyedSubtree(
          key: const Key('vehicle_status_banner'),
          child: message == null
              ? Align(alignment: AlignmentDirectional.centerStart, child: badge)
              : SaddleCard(
                  tone: view.tone,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: SaddleSpacing.sm,
                    children: [
                      badge,
                      Text(
                        message,
                        style: t.callout.copyWith(color: c.inkSecondary),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
