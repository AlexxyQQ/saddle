import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../formatters/route_speed_palette.dart';
import '../../models/ride_replay_frame.dart';

class RideReplayPath extends StatelessWidget {
  const RideReplayPath({
    required this.frame,
    required this.palette,
    required this.width,
    super.key,
  });

  static const double borderWidth = 2;

  final ValueListenable<RideReplayFrame?> frame;
  final RouteSpeedPalette palette;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    return ValueListenableBuilder<RideReplayFrame?>(
      valueListenable: frame,
      builder: (context, current, _) => current == null
          ? const SizedBox.shrink()
          : PolylineLayer(
              key: const Key('ride_replay_path'),
              polylines: [
                for (final segment in palette.segments(
                  route: current.travelled,
                ))
                  Polyline(
                    points: segment.points,
                    color: segment.color,
                    strokeWidth: width,
                    borderColor: c.ink,
                    borderStrokeWidth: borderWidth,
                  ),
              ],
            ),
    );
  }
}
