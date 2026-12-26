import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/geo_point.dart';
import '../../bloc/navigation_bloc.dart';
import '../../enums/navigation_stage.dart';
import 'navigation_guidance_banner.dart';
import 'navigation_guidance_panel.dart';
import 'navigation_map.dart';
import 'navigation_pick_panel.dart';
import 'navigation_preview_panel.dart';

class NavigationMapStage extends StatelessWidget {
  const NavigationMapStage({
    required this.state,
    required this.onLongPress,
    super.key,
  });

  final NavigationState state;
  final ValueChanged<GeoPoint> onLongPress;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final guiding = state.stage == NavigationStage.guiding;
    final route = state.route;
    return Column(
      key: const Key('navigation_map_stage'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              NavigationMap(
                key: ValueKey((state.stage, guiding ? null : route?.distanceM)),
                shape: route?.shape ?? const [],
                center: state.mapCenter,
                position: guiding ? state.guidance.position : state.here,
                destination: state.destination?.point,
                pin: state.stage == NavigationStage.pick
                    ? state.picked?.point
                    : null,
                follow: guiding,
                onLongPress: onLongPress,
              ),
              if (guiding)
                Positioned(
                  left: SaddleSpacing.md,
                  right: SaddleSpacing.md,
                  top: SaddleSpacing.md,
                  child: NavigationGuidanceBanner(guidance: state.guidance),
                ),
            ],
          ),
        ),
        ColoredBox(
          color: c.canvas,
          child: SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height / 2,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(SaddleSpacing.lg),
                child: switch (state.stage) {
                  NavigationStage.pick => NavigationPickPanel(state: state),
                  NavigationStage.preview => NavigationPreviewPanel(
                    state: state,
                  ),
                  _ => NavigationGuidancePanel(state: state),
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
