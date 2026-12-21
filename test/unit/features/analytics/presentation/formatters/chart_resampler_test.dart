import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/analytics/domain/entities/chart_point.dart';
import 'package:saddle/features/analytics/presentation/formatters/chart_resampler.dart';
import 'package:saddle/features/analytics/presentation/formatters/tile_span.dart';

void main() {
  test('bars interpolates and handles empty or equal counts', () {
    expect(ChartResampler.bars(source: [1, 3], count: 2), [1, 3]);
    expect(ChartResampler.bars(source: [], count: 2), [0, 0]);
    expect(ChartResampler.bars(source: [0, 10], count: 3), [0, 5, 10]);
  });

  test('series resamples evenly and rejects short input', () {
    expect(
      ChartResampler.series(
        points: const [ChartPoint(t: 0, value: 1)],
        samples: 3,
      ),
      isEmpty,
    );
    expect(
      ChartResampler.series(
        points: const [
          ChartPoint(t: 0, value: 0),
          ChartPoint(t: 10, value: 10),
        ],
        samples: 3,
      ),
      [0, 5, 10],
    );
  });

  test('tile span stretches only the last tile of an open row', () {
    int span(int index) => TileSpan.resolve(
      index: index,
      span: 1,
      count: 3,
      remainder: 3,
      columns: 4,
    );
    expect(span(0), 1);
    expect(span(2), 2);
  });
}
