import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/care/domain/helpers/low_fuel_watch.dart';

void main() {
  test('low fuel by range fires once, then rearms after a refuel', () {
    final watch = LowFuelWatch(limitKm: 25);
    expect(watch.feed(rangeKm: 30, bars: null, now: 0), isFalse);
    expect(watch.feed(rangeKm: 24, bars: null, now: 1000), isFalse);
    expect(watch.feed(rangeKm: 24, bars: null, now: 31000), isTrue);
    expect(watch.feed(rangeKm: 20, bars: null, now: 90000), isFalse);
    expect(watch.feed(rangeKm: 150, bars: null, now: 100000), isFalse);
    expect(watch.feed(rangeKm: 22, bars: null, now: 200000), isFalse);
    expect(watch.feed(rangeKm: 22, bars: null, now: 230000), isTrue);
  });

  test('low fuel falls back to the stock bar rule', () {
    final watch = LowFuelWatch(limitKm: 25);
    expect(watch.feed(rangeKm: null, bars: 2, now: 0), isFalse);
    expect(watch.feed(rangeKm: 0, bars: 1, now: 1000), isFalse);
    expect(watch.feed(rangeKm: 0, bars: 1, now: 31000), isTrue);
  });
}
