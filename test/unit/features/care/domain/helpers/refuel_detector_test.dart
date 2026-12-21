import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/care/domain/helpers/refuel_detector.dart';

void main() {
  test('a refuel needs a jump held while standing', () {
    final detector = RefuelDetector(level: 2);
    expect(detector.feed(bars: 5, standing: true, now: 0), isFalse);
    expect(detector.feed(bars: 5, standing: true, now: 5000), isFalse);
    expect(detector.feed(bars: 5, standing: true, now: 10000), isTrue);
    expect(detector.feed(bars: 5, standing: true, now: 20000), isFalse);
    expect(detector.baseline, 5);
  });

  test('wobble and short spikes are ignored', () {
    final detector = RefuelDetector(level: 3);
    expect(detector.feed(bars: 4, standing: true, now: 0), isFalse);
    expect(detector.feed(bars: 4, standing: true, now: 60000), isFalse);
    expect(detector.feed(bars: 6, standing: true, now: 61000), isFalse);
    expect(detector.feed(bars: 3, standing: true, now: 65000), isFalse);
    expect(detector.feed(bars: 6, standing: true, now: 66000), isFalse);
    expect(detector.feed(bars: 3, standing: true, now: 80000), isFalse);
    expect(detector.baseline, 3);
  });

  test('a refuel waits until the scooter stands', () {
    final detector = RefuelDetector(level: 1);
    expect(detector.feed(bars: 5, standing: false, now: 0), isFalse);
    expect(detector.feed(bars: 5, standing: false, now: 20000), isFalse);
    expect(detector.feed(bars: 5, standing: true, now: 25000), isTrue);
  });

  test('a fuel drop settles and a short zero is ignored', () {
    final detector = RefuelDetector(level: 5);
    expect(detector.feed(bars: 0, standing: true, now: 0), isFalse);
    expect(detector.feed(bars: 5, standing: true, now: 2000), isFalse);
    expect(detector.baseline, 5);
    expect(detector.feed(bars: 3, standing: false, now: 3000), isFalse);
    expect(detector.feed(bars: 3, standing: false, now: 14000), isFalse);
    expect(detector.baseline, 3);
  });

  test('the first reading sets the baseline', () {
    final detector = RefuelDetector();
    expect(detector.feed(bars: 4, standing: true, now: 0), isFalse);
    expect(detector.baseline, 4);
  });
}
