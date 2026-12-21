import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/services/vehicle/domain/enums/vehicle_link_status.dart';
import '../../bloc/dashboard_bloc.dart';
import '../../enums/dashboard_status_content.dart';

class DashboardControls extends StatelessWidget {
  const DashboardControls({required this.state, required this.pill, super.key});
  final DashboardState state;
  final bool pill;

  @override
  Widget build(BuildContext context) {
    final status = state.status;
    final id = pill ? 'dashboard_status' : 'dashboard_cta';
    void toggle() =>
        context.read<DashboardBloc>().add(const DashboardConnectionToggled());
    final VoidCallback? onPressed = state.loading ? null : toggle;

    if (pill) {
      final tone = switch (status) {
        VehicleLinkStatus.connected => SaddleTone.success,
        VehicleLinkStatus.connecting => SaddleTone.warning,
        VehicleLinkStatus.disconnected => SaddleTone.neutral,
      };
      return Semantics(
        identifier: id,
        container: true,
        liveRegion: true,
        child: Pressable(
          key: Key(id),
          onTap: onPressed,
          haptic: SaddleHaptic.light,
          focusBorderRadius: SaddleRadii.pillAll,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: SaddleSpacing.minTouchTarget,
              minHeight: SaddleSpacing.minTouchTarget,
            ),
            child: Center(
              child: SaddleStatusBadge(
                label: status.label,
                tone: tone,
                dot: true,
                pulse: status.connected,
              ),
            ),
          ),
        ),
      );
    }
    return Semantics(
      identifier: id,
      container: true,
      child: SaddleButton(
        key: Key(id),
        label: status.action,
        icon: status.icon,
        variant: status.connected
            ? SaddleButtonVariant.secondary
            : SaddleButtonVariant.primary,
        expand: true,
        onPressed: onPressed,
      ),
    );
  }
}
