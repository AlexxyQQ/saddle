import 'package:flutter/material.dart';

import '../../../../../../core/presentation/design/design.dart';
import '../../../../domain/entities/vehicle.dart';
import '../../../../domain/enums/pairing_status.dart';
import '../../../enums/pairing_status_content.dart';

class PairingDevicePill extends StatelessWidget {
  const PairingDevicePill({
    required this.vehicle,
    required this.status,
    super.key,
  });
  final Vehicle vehicle;
  final PairingStatus status;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    Localizations.localeOf(context);
    final connected = status == PairingStatus.connected;
    final meta = status.meta(rssi: vehicle.rssi);
    return SaddleCard.glass(
      padding: const EdgeInsets.symmetric(
        horizontal: SaddleSpacing.lg,
        vertical: SaddleSpacing.md,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: SaddleSpacing.md,
        runSpacing: SaddleSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(vehicle.name, style: t.bodyStrong.copyWith(color: c.ink)),
          SaddleStatusBadge(
            label: meta,
            tone: connected ? SaddleTone.success : SaddleTone.accent,
            dot: true,
            pulse: !connected,
          ),
        ],
      ),
    );
  }
}
