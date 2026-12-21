import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../enums/ride_replay_speed.dart';

class RideReplaySpeedMenu extends StatelessWidget {
  const RideReplaySpeedMenu({
    required this.speed,
    required this.onSelected,
    super.key,
  });

  final RideReplaySpeed speed;
  final ValueChanged<RideReplaySpeed> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final label = LocaleKeys.features_analytics_playbackSpeed.tr();
    return Semantics(
      identifier: 'ride_playback_speed',
      container: true,
      button: true,
      label: label,
      value: speed.label,
      child: PopupMenuButton<RideReplaySpeed>(
        key: const Key('ride_playback_speed'),
        tooltip: label,
        initialValue: speed,
        onSelected: onSelected,
        itemBuilder: (_) => [
          for (final option in RideReplaySpeed.values)
            PopupMenuItem<RideReplaySpeed>(
              key: Key('ride_playback_speed_${option.name}'),
              value: option,
              child: Semantics(
                identifier: 'ride_playback_speed_${option.name}',
                child: Text(option.label),
              ),
            ),
        ],
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: SaddleSpacing.minTouchTarget,
            minHeight: SaddleSpacing.minTouchTarget,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: ExcludeSemantics(
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: c.surfaceSunken,
                  shape: SaddleRadii.pillShape(
                    side: BorderSide(color: c.stroke),
                  ),
                ),
                child: Padding(
                  padding: SaddleSpacing.chipInsets,
                  child: Text(
                    speed.label,
                    style: SaddleType.of(
                      context,
                    ).callout.copyWith(color: c.ink),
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
