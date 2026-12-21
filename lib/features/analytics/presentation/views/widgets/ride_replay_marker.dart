import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../formatters/replay_format.dart';
import '../../models/ride_replay_frame.dart';

class RideReplayMarker extends StatelessWidget {
  const RideReplayMarker({
    required this.frame,
    required this.locale,
    super.key,
  });

  static const double size = 32;
  static const double bubbleWidth = 160;
  static const double bubbleHeight = 56;

  final ValueListenable<RideReplayFrame?> frame;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    return ValueListenableBuilder<RideReplayFrame?>(
      valueListenable: frame,
      builder: (context, current, _) => current == null
          ? const SizedBox.shrink()
          : MarkerLayer(
              markers: [
                Marker(
                  point: current.position,
                  width: size,
                  height: size,
                  child: DecoratedBox(
                    key: const Key('ride_replay_marker'),
                    decoration: BoxDecoration(
                      color: c.accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.onAccent, width: 2),
                    ),
                    child: Transform.rotate(
                      angle: current.headingDeg * math.pi / 180,
                      child: Icon(
                        Icons.navigation_rounded,
                        color: c.onAccent,
                        size: SaddleSpacing.xl,
                      ),
                    ),
                  ),
                ),
                Marker(
                  point: current.position,
                  width: bubbleWidth,
                  height: bubbleHeight,
                  alignment: Alignment.topCenter,
                  rotate: true,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          color: c.surfaceRaised,
                          shape: SaddleRadii.pillShape(
                            side: BorderSide(color: c.strokeStrong),
                          ),
                        ),
                        child: Padding(
                          padding: SaddleSpacing.chipInsets,
                          child: Text(
                            ReplayFormat.marker(frame: current, locale: locale),
                            key: const Key('ride_replay_readout'),
                            style: t.caption.copyWith(color: c.ink),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
