import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/navigation/domain/helpers/reroute_throttle.dart';

void main() {
  late RerouteThrottle throttle;

  setUp(() => throttle = RerouteThrottle());

  test('the first reroute is allowed', () {
    expect(throttle.allow(now: 0), isTrue);
  });

  test('a second one waits 15 s', () {
    throttle.attempted(now: 1000);
    expect(throttle.allow(now: 15999), isFalse);
    expect(throttle.allow(now: 16000), isTrue);
  });

  test('each failure doubles the wait up to a minute', () {
    throttle
      ..attempted(now: 0)
      ..failed(now: 0);
    expect(throttle.allow(now: 29999), isFalse);
    expect(throttle.allow(now: 30000), isTrue);
    throttle
      ..attempted(now: 30000)
      ..failed(now: 30000);
    expect(throttle.allow(now: 89999), isFalse);
    expect(throttle.allow(now: 90000), isTrue);
    throttle
      ..attempted(now: 90000)
      ..failed(now: 90000);
    expect(throttle.allow(now: 149999), isFalse);
    expect(throttle.allow(now: 150000), isTrue);
  });

  test('a success returns to the short wait', () {
    throttle
      ..failed(now: 0)
      ..failed(now: 0)
      ..succeeded()
      ..attempted(now: 0);
    expect(throttle.allow(now: 15000), isTrue);
  });
}
