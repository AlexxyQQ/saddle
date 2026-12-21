import 'package:flutter/material.dart';

import '../../../../../../core/presentation/design/design.dart';
import '../../../../../permission/domain/enums/app_permission.dart';
import '../../../bloc/permissions/onboarding_permissions_bloc.dart';
import '../../../enums/cluster_hotspot_tone.dart';
import '../../../enums/cluster_permission_content.dart';

class ClusterDockButton extends StatelessWidget {
  const ClusterDockButton({
    required this.permission,
    required this.item,
    required this.onPressed,
    super.key,
  });

  final AppPermission permission;

  final ClusterPermissionItem item;

  final VoidCallback? onPressed;

  static const double targetSize = 48;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final tone = item.tone;
    final identifier = permission.dockIdentifier;
    final enabled = onPressed != null && tone.isActionable;
    final (Color fill, Color border, Color icon) = switch (tone) {
      ClusterHotspotTone.granted => (
        c.accent.withValues(alpha: 0.15),
        c.accent.withValues(alpha: 0.6),
        c.accent,
      ),
      ClusterHotspotTone.pending => (
        c.glassFill,
        c.warning.withValues(alpha: 0.55),
        c.warning,
      ),
      ClusterHotspotTone.unavailable => (
        c.glassFill,
        c.glassBorder,
        c.inkSecondary.withValues(alpha: 0.4),
      ),
    };
    return Semantics(
      identifier: identifier,
      button: true,
      enabled: enabled,
      label: item.dockLabel,
      excludeSemantics: true,
      onTap: enabled ? onPressed : null,
      child: Pressable(
        key: Key(identifier),
        onTap: enabled ? onPressed : null,
        pressedScale: 0.9,
        focusBorderRadius: SaddleRadii.pillAll,
        child: SizedBox.square(
          dimension: targetSize,
          child: Center(
            child: SpringBuilder(
              value: tone == ClusterHotspotTone.granted ? 1 : 0,
              spring: SaddleSpring.bouncy,
              builder: (context, v, child) => Transform.scale(
                scale: 1 + 0.12 * (v > 0 && v < 1 ? v * (1 - v) * 4 : 0),
                child: child,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: fill,
                  shape: BoxShape.circle,
                  border: Border.all(color: border),
                  boxShadow: tone == ClusterHotspotTone.granted
                      ? [
                          BoxShadow(
                            color: c.accent.withValues(alpha: 0.22),
                            blurRadius: 12,
                          ),
                        ]
                      : null,
                ),
                child: Icon(permission.clusterIcon, size: 18, color: icon),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
