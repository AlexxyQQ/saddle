import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/navigation/domain/helpers/off_route_watch.dart';

void main() {
  late OffRouteWatch watch;

  setUp(() => watch = OffRouteWatch());

  bool observe(double lateral, int t, {double accuracy = 5}) =>
      watch.observe(lateralM: lateral, accuracyM: accuracy, t: t);

  test('staying on the road never trips it', () {
    for (var t = 0; t < 20000; t += 1000) {
      expect(observe(10, t), isFalse);
    }
  });

  test('one far fix is not enough', () {
    expect(observe(200, 0), isFalse);
  });

  test('three far fixes spread over 5 s trip it', () {
    expect(observe(80, 0), isFalse);
    expect(observe(80, 2500), isFalse);
    expect(observe(80, 5000), isTrue);
  });

  test('many far fixes in under 5 s do not trip it', () {
    for (var t = 0; t < 4000; t += 500) {
      expect(observe(80, t), isFalse);
    }
  });

  test('returning to the road clears the count', () {
    observe(80, 0);
    observe(80, 2500);
    expect(observe(10, 3000), isFalse);
    expect(observe(80, 3500), isFalse);
    expect(observe(80, 6000), isFalse);
    expect(observe(80, 8500), isTrue);
  });

  test('a poor fix needs a larger offset', () {
    for (var t = 0; t <= 10000; t += 1000) {
      expect(observe(70, t, accuracy: 30), isFalse);
    }
  });

  test('a fix worse than 100 m is ignored and keeps the state', () {
    observe(80, 0);
    observe(80, 2500);
    expect(observe(5, 3000, accuracy: 150), isFalse);
    expect(observe(80, 5000), isTrue);
  });

  test('reset forgets the history', () {
    observe(80, 0);
    observe(80, 2500);
    watch.reset();
    expect(observe(80, 5000), isFalse);
  });
}
