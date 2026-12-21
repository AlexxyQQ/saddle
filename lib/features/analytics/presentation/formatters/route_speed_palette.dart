import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/presentation/design/tokens/saddle_colors.dart';
import '../../domain/entities/route_point.dart';
import '../models/route_segment.dart';

@immutable
class RouteSpeedPalette {
  const RouteSpeedPalette({required this.colors, required this.maxKmh});

  factory RouteSpeedPalette.of({
    required SaddleColors colors,
    required List<RoutePoint> route,
  }) => RouteSpeedPalette(
    colors: [colors.accent, colors.success, colors.warning, colors.danger],
    maxKmh: scaleFor(route: route),
  );

  static const int steps = 16;
  static const double minScaleKmh = 20;
  static const double scaleStepKmh = 10;
  static const double scalePercentile = 0.95;

  final List<Color> colors;
  final double maxKmh;

  static double scaleFor({required List<RoutePoint> route}) {
    if (route.isEmpty) {
      return minScaleKmh;
    }
    final speeds = route.map((point) => point.speedKmh).toList()..sort();
    final index = ((speeds.length - 1) * scalePercentile).round();
    final top = (speeds[index] / scaleStepKmh).ceil() * scaleStepKmh;
    return math.max(minScaleKmh, top);
  }

  int stepAt({required double kmh}) {
    final ratio = maxKmh <= 0 ? 0.0 : (kmh / maxKmh).clamp(0.0, 1.0);
    return (ratio * (steps - 1)).round();
  }

  Color colorAt({required double kmh}) => stepColor(step: stepAt(kmh: kmh));

  Color stepColor({required int step}) {
    final position = step / (steps - 1) * (colors.length - 1);
    final index = math.min(position.floor(), colors.length - 2);
    return Color.lerp(colors[index], colors[index + 1], position - index)!;
  }

  List<RouteSegment> segments({required List<RoutePoint> route}) {
    final out = <RouteSegment>[];
    int? runStep;
    var run = <LatLng>[];
    for (var i = 1; i < route.length; i++) {
      final a = route[i - 1];
      final b = route[i];
      final step = stepAt(kmh: (a.speedKmh + b.speedKmh) / 2);
      final to = LatLng(b.latitude, b.longitude);
      if (step == runStep) {
        run.add(to);
        continue;
      }
      if (runStep != null) {
        out.add(
          RouteSegment(
            points: run,
            color: stepColor(step: runStep),
          ),
        );
      }
      runStep = step;
      run = [LatLng(a.latitude, a.longitude), to];
    }
    if (runStep != null) {
      out.add(
        RouteSegment(
          points: run,
          color: stepColor(step: runStep),
        ),
      );
    }
    return out;
  }
}
