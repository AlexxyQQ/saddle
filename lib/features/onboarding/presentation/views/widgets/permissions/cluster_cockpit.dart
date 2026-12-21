import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../../core/presentation/design/design.dart';
import '../../../../../permission/domain/enums/app_permission.dart';
import '../../../bloc/permissions/onboarding_permissions_bloc.dart';
import '../../../enums/cluster_hotspot_tone.dart';
import '../shared/widgets_exports.dart';
import 'cluster_cockpit_painter.dart';
import 'cluster_geometry.dart';
import 'cluster_hotspot.dart';

class ClusterCockpit extends StatefulWidget {
  const ClusterCockpit({
    required this.state,
    required this.onPermissionTapped,
    super.key,
  });

  final OnboardingPermissionsState state;

  final ValueChanged<AppPermission>? onPermissionTapped;

  static const Duration pulseDuration = Duration(milliseconds: 2000);

  static const Duration settleDuration = Duration(milliseconds: 620);

  @override
  State<ClusterCockpit> createState() => _ClusterCockpitState();
}

class _ClusterCockpitState extends State<ClusterCockpit>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: ClusterCockpit.pulseDuration,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse
        ..stop()
        ..value = 0;
    } else if (!_pulse.isAnimating) {
      unawaited(_pulse.repeat());
    }
  }

  @override
  void didUpdateWidget(ClusterCockpit oldWidget) {
    super.didUpdateWidget(oldWidget);
    for (final permission in OnboardingPermissionsState.clusterOrder) {
      final was = oldWidget.state.itemFor(permission: permission).tone;
      final now = widget.state.itemFor(permission: permission).tone;
      if (was != ClusterHotspotTone.granted &&
          now == ClusterHotspotTone.granted) {
        unawaited(Haptics.play(SaddleHaptic.success));
        break;
      }
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final painter = ClusterCockpitPainter(
      cowlLight: cowlRed(c, 600),
      cowlDark: cowlRed(c, 900),
      metal: c.surface,
      glass: c.surface,
      edge: c.ink,
      glow: c.accent,
      fade: c.canvas,
    );
    return Semantics(
      container: true,
      image: true,
      label: LocaleKeys.features_onboarding_permissions_clusterLabel.tr(),
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
        duration: reduceMotion ? Duration.zero : ClusterCockpit.settleDuration,
        curve: const Cubic(0.22, 1, 0.36, 1),
        builder: (context, value, child) => Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - value)),
            child: Transform.scale(scale: 0.95 + 0.05 * value, child: child),
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final geometry = ClusterGeometry.of(size: constraints.biggest);
            return Stack(
              children: [
                Positioned.fill(
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (bounds) => LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [c.ink, c.ink.withValues(alpha: 0)],
                      stops: const [0.66, 1],
                    ).createShader(bounds),
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: painter,
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
                if (geometry.grid.width > 0 && geometry.grid.height > 0)
                  for (
                    var i = 0;
                    i < OnboardingPermissionsState.clusterOrder.length;
                    i++
                  )
                    Positioned.fromRect(
                      rect: geometry.cell(index: i),
                      child: _hotspot(
                        permission: OnboardingPermissionsState.clusterOrder[i],
                        reduceMotion: reduceMotion,
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _hotspot({
    required AppPermission permission,
    required bool reduceMotion,
  }) {
    final item = widget.state.itemFor(permission: permission);
    final onTapped = widget.onPermissionTapped;
    return ClusterHotspot(
      permission: permission,
      tone: item.tone,
      pulse: _pulse,
      reduceMotion: reduceMotion,
      onTap: onTapped == null || !item.tone.isActionable
          ? null
          : () => onTapped(permission),
    );
  }
}
