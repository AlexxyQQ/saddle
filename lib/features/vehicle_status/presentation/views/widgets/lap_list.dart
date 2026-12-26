import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/lap_record.dart';
import '../../formatters/vehicle_status_format.dart';

class LapList extends StatelessWidget {
  const LapList({required this.laps, super.key});

  final List<LapRecord> laps;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final fastest = laps.isEmpty
        ? null
        : laps.reduce((a, b) => a.timeCs <= b.timeCs ? a : b);
    return Column(
      key: const Key('vehicle_status_laps'),
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: SaddleSpacing.sm,
      children: [
        Semantics(
          header: true,
          child: Text(
            LocaleKeys.features_vehicleStatus_track_laps.tr(),
            style: t.bodyStrong.copyWith(color: c.ink),
          ),
        ),
        if (laps.isEmpty)
          Text(
            LocaleKeys.features_vehicleStatus_track_noLaps.tr(),
            style: t.callout.copyWith(color: c.inkSecondary),
          )
        else
          for (final lap in laps.reversed)
            Semantics(
              container: true,
              label: LocaleKeys.features_vehicleStatus_track_lapSpoken.tr(
                args: [
                  '${lap.number}',
                  VehicleStatusFormat.lap(timeCs: lap.timeCs),
                  if (lap == fastest)
                    LocaleKeys.features_vehicleStatus_track_fastest.tr()
                  else
                    '',
                ],
              ),
              excludeSemantics: true,
              child: SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: SaddleSpacing.sm,
                  runSpacing: SaddleSpacing.xs,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      LocaleKeys.features_vehicleStatus_track_lapNumber.tr(
                        args: ['${lap.number}'],
                      ),
                      style: t.body.copyWith(color: c.ink),
                    ),
                    Wrap(
                      spacing: SaddleSpacing.sm,
                      runSpacing: SaddleSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (lap == fastest)
                          SaddleStatusBadge(
                            label: LocaleKeys
                                .features_vehicleStatus_track_fastest
                                .tr(),
                            tone: SaddleTone.success,
                            icon: Icons.bolt_rounded,
                          ),
                        Text(
                          VehicleStatusFormat.lap(timeCs: lap.timeCs),
                          style: t.numericLarge.copyWith(
                            fontSize: 16,
                            color: c.ink,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        Text(
          LocaleKeys.features_vehicleStatus_track_lapNote.tr(),
          style: t.caption.copyWith(color: c.inkSecondary),
        ),
      ],
    );
  }
}
