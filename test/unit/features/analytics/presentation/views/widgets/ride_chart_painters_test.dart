import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/analytics/presentation/views/widgets/chart_scrub.dart';
import 'package:saddle/features/analytics/presentation/views/widgets/ride_bar_chart_painter.dart';
import 'package:saddle/features/analytics/presentation/views/widgets/ride_line_chart_painter.dart';

void main() {
  final scrub = ValueNotifier<ChartScrub?>(null);
  tearDownAll(scrub.dispose);

  test('settled bars are proportional to their values and equally spaced', () {
    final canvas = TestRecordingCanvas();
    RideBarChartPainter(
      from: const [0, 2, 4],
      to: const [0, 2, 4],
      labels: const [],
      enter: kAlwaysCompleteAnimation,
      morph: kAlwaysCompleteAnimation,
      selection: kAlwaysDismissedAnimation,
      scrub: scrub,
      valueLabel: (_, value) => '$value',
      barColor: Colors.blue,
      axisColor: Colors.black,
      labelStyle: const TextStyle(),
      calloutStyle: const TextStyle(),
      calloutFill: Colors.white,
      calloutBorder: Colors.black,
      textDirection: TextDirection.ltr,
    ).paint(canvas, const Size(300, 104));
    final bars = canvas.invocations
        .where((i) => i.invocation.memberName == #drawRRect)
        .map((i) => (i.invocation.positionalArguments.first as RRect).outerRect)
        .toList();
    expect(bars, hasLength(2));
    expect(bars[0].width, closeTo(70, .001));
    expect(bars[1].left - bars[0].left, closeTo(100, .001));
    expect(bars[1].height, closeTo(bars[0].height * 2, .001));
    expect(bars[0].bottom, closeTo(104, .001));
  });

  test('bars morph from the previous dataset instead of restarting', () {
    final canvas = TestRecordingCanvas();
    RideBarChartPainter(
      from: const [4, 4],
      to: const [0, 4],
      labels: const [],
      enter: kAlwaysCompleteAnimation,
      morph: const AlwaysStoppedAnimation(.5),
      selection: kAlwaysDismissedAnimation,
      scrub: scrub,
      valueLabel: (_, value) => '$value',
      barColor: Colors.blue,
      axisColor: Colors.black,
      labelStyle: const TextStyle(),
      calloutStyle: const TextStyle(),
      calloutFill: Colors.white,
      calloutBorder: Colors.black,
      textDirection: TextDirection.ltr,
    ).paint(canvas, const Size(200, 104));
    final bars = canvas.invocations
        .where((i) => i.invocation.memberName == #drawRRect)
        .map((i) => (i.invocation.positionalArguments.first as RRect).outerRect)
        .toList();
    expect(bars, hasLength(2));
    expect(bars[0].height, closeTo(bars[1].height / 2, .001));
  });

  test('settled line spans the width and puts the peak at the plot top', () {
    final canvas = TestRecordingCanvas();
    RideLineChartPainter(
      from: const [0, 4, 0],
      to: const [0, 4, 0],
      enter: kAlwaysCompleteAnimation,
      morph: kAlwaysCompleteAnimation,
      selection: kAlwaysDismissedAnimation,
      scrub: scrub,
      valueLabel: (value) => '$value',
      lineColor: Colors.blue,
      axisColor: Colors.black,
      markerRing: Colors.white,
      calloutStyle: const TextStyle(),
      calloutFill: Colors.white,
      calloutBorder: Colors.black,
      textDirection: TextDirection.ltr,
    ).paint(canvas, const Size(100, 104));
    final line =
        canvas.invocations.last.invocation.positionalArguments.first as Path;
    final bounds = line.getBounds();
    expect(bounds.left, closeTo(0, .001));
    expect(bounds.right, closeTo(100, .001));
    expect(bounds.bottom, closeTo(104, .001));
    expect(bounds.top, lessThan(104));
  });
}
