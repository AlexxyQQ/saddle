import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/services/vehicle/domain/enums/vehicle_warning.dart';
import '../../enums/vehicle_warning_content.dart';

class HealthWarnings extends StatelessWidget {
  const HealthWarnings({required this.warnings, super.key});

  final Set<VehicleWarning> warnings;

  @override
  Widget build(BuildContext context) {
    final ordered = VehicleWarning.values.where(warnings.contains).toList();
    return Semantics(
      identifier: 'vehicle_status_warnings',
      container: true,
      liveRegion: true,
      child: KeyedSubtree(
        key: const Key('vehicle_status_warnings'),
        child: ordered.isEmpty
            ? SaddleStatusBadge(
                label: LocaleKeys.features_vehicleStatus_health_noWarnings.tr(),
                tone: SaddleTone.success,
                icon: Icons.check_circle_outline_rounded,
              )
            : Wrap(
                spacing: SaddleSpacing.sm,
                runSpacing: SaddleSpacing.sm,
                children: [
                  for (final warning in ordered)
                    Semantics(
                      container: true,
                      label: warning.spokenLabel,
                      excludeSemantics: true,
                      child: SaddleStatusBadge(
                        label: warning.label,
                        tone: warning.tone,
                        icon: warning.icon,
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
