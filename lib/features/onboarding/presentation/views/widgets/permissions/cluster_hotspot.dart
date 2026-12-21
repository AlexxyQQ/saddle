import 'package:flutter/material.dart';

import '../../../../../../core/presentation/design/design.dart';
import '../../../../../permission/domain/enums/app_permission.dart';
import '../../../enums/cluster_hotspot_tone.dart';
import '../../../enums/cluster_permission_content.dart';
import 'cluster_hotspot_painter.dart';

class ClusterHotspot extends StatelessWidget {
  const ClusterHotspot({
    required this.permission,
    required this.tone,
    required this.pulse,
    required this.reduceMotion,
    required this.onTap,
    super.key,
  });

  final AppPermission permission;
  final ClusterHotspotTone tone;
  final Animation<double> pulse;
  final bool reduceMotion;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final color = switch (tone) {
      ClusterHotspotTone.granted => c.accent,
      ClusterHotspotTone.pending => c.warning,
      ClusterHotspotTone.unavailable => c.inkSecondary,
    };
    return ExcludeSemantics(
      child: GestureDetector(
        key: Key(permission.hotspotIdentifier),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SpringBuilder(
          value: tone == ClusterHotspotTone.granted ? 1 : 0,
          spring: SaddleSpring.bouncy,
          builder: (context, v, child) => Transform.scale(
            scale: tone == ClusterHotspotTone.granted ? 0.8 + 0.2 * v : 1,
            child: child,
          ),
          child: RepaintBoundary(
            child: CustomPaint(
              painter: ClusterHotspotPainter(
                tone: tone,
                color: color,
                pulse: pulse,
                reduceMotion: reduceMotion,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) => Center(
                  child: Icon(
                    permission.clusterIcon,
                    size: (constraints.maxHeight * 0.65).clamp(0.0, 16.0),
                    color: tone == ClusterHotspotTone.unavailable
                        ? color.withValues(alpha: 0.35)
                        : color,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
