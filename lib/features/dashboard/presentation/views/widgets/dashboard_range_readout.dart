import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../enums/range_source_content.dart';
import '../../enums/range_tone.dart';
import '../../models/range_reading.dart';

class DashboardRangeReadout extends StatefulWidget {
  const DashboardRangeReadout({
    required this.reading,
    required this.number,
    super.key,
  });

  static const int announceStepKm = 5;

  final RangeReading reading;
  final NumberFormat number;

  @override
  State<DashboardRangeReadout> createState() => _DashboardRangeReadoutState();
}

class _DashboardRangeReadoutState extends State<DashboardRangeReadout> {
  late int _announcedKm;
  late bool _armed;
  bool _announce = false;

  @override
  void initState() {
    super.initState();
    _announcedKm = widget.reading.km;
    _armed = !widget.reading.tone.isAlert;
  }

  @override
  void didUpdateWidget(DashboardRangeReadout oldWidget) {
    super.didUpdateWidget(oldWidget);
    final reading = widget.reading;
    final before = oldWidget.reading;
    if (reading.tone.isAlert) {
      if (_armed && !before.tone.isAlert) {
        _armed = false;
        unawaited(Haptics.play(SaddleHaptic.warning));
      }
    } else if (reading.km >= RangeTone.lowKm + RangeTone.rearmMarginKm) {
      _armed = true;
    }
    _announce =
        reading.tone != before.tone ||
        reading.source != before.source ||
        (reading.km - _announcedKm).abs() >=
            DashboardRangeReadout.announceStepKm;
    if (_announce) {
      _announcedKm = reading.km;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final reading = widget.reading;
    final tone = reading.tone;
    final fraction = reading.fraction;
    final spoken = [
      (reading.isEstimated
              ? LocaleKeys.features_dashboard_range_semanticEstimated
              : LocaleKeys.features_dashboard_range_semantic)
          .tr(args: [widget.number.format(reading.km)]),
      ?tone.label,
    ].join(', ');
    return Semantics(
      identifier: 'dashboard_range',
      container: true,
      liveRegion: _announce,
      label: spoken,
      excludeSemantics: true,
      child: SaddleCard(
        key: const Key('dashboard_range'),
        tone: tone.tone,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    LocaleKeys.features_dashboard_range_title
                        .tr()
                        .toUpperCase(),
                    style: t.overline.copyWith(color: c.inkSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (tone.label case final label?) ...[
                  const SizedBox(width: SaddleSpacing.sm),
                  Flexible(
                    child: SaddleStatusBadge(
                      key: const Key('dashboard_range_alert'),
                      label: label,
                      tone: tone.tone,
                      icon: Icons.local_gas_station_outlined,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: SaddleSpacing.xs),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  RollingDigits(
                    value: reading.km.toDouble(),
                    format: (value) => widget.number.format(value.round()),
                    style: t.displayXL.copyWith(
                      color: tone.isAlert ? tone.tone.foreground(c) : c.ink,
                    ),
                  ),
                  const SizedBox(width: SaddleSpacing.sm),
                  Text(
                    LocaleKeys.features_dashboard_range_unit.tr(),
                    style: t.title2.copyWith(color: c.inkSecondary),
                  ),
                ],
              ),
            ),
            if (fraction != null) ...[
              const SizedBox(height: SaddleSpacing.md),
              SaddleProgressBar(
                key: const Key('dashboard_range_bar'),
                value: fraction,
                tone: tone.tone,
                height: 10,
              ),
            ],
            const SizedBox(height: SaddleSpacing.sm),
            Text(
              reading.source.caption,
              key: const Key('dashboard_range_source'),
              style: t.footnote.copyWith(color: c.inkSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
