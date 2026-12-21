import '../../domain/entities/chart_point.dart';

abstract final class ChartResampler {
  static List<double> bars({required List<double> source, required int count}) {
    if (count == source.length) {
      return source;
    }
    if (source.isEmpty) {
      return List<double>.filled(count, 0);
    }
    return [
      for (var i = 0; i < count; i++)
        () {
          final position = count == 1
              ? 0.0
              : i * (source.length - 1) / (count - 1);
          final low = position.floor();
          final high = (low + 1).clamp(0, source.length - 1);
          return source[low] + (source[high] - source[low]) * (position - low);
        }(),
    ];
  }

  static List<double> series({
    required List<ChartPoint> points,
    required int samples,
  }) {
    if (points.length < 2) {
      return const [];
    }
    final first = points.first.t;
    final last = points.last.t;
    final span = last - first > 1 ? last - first : 1;
    var cursor = 0;
    return [
      for (var i = 0; i < samples; i++)
        () {
          final time = first + span * i / (samples - 1);
          while (cursor < points.length - 2 && points[cursor + 1].t < time) {
            cursor++;
          }
          final a = points[cursor];
          final b = points[cursor + 1];
          final gap = b.t - a.t;
          final f = gap <= 0 ? 0.0 : ((time - a.t) / gap).clamp(0.0, 1.0);
          return a.value + (b.value - a.value) * f;
        }(),
    ];
  }
}
