import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/crash_alert/domain/helpers/crash_arming.dart';

void main() {
  late CrashArming arming;

  setUp(() => arming = CrashArming());

  bool update({
    required bool connected,
    required double? speed,
    required int now,
  }) => arming.update(
    connected: connected,
    speedKmh: speed,
    movingKmh: 10,
    nowMs: now,
  );

  test('stays off while connected and standing still', () {
    expect(update(connected: true, speed: 0, now: 0), isFalse);
  });

  test('turns on once moving', () {
    expect(update(connected: true, speed: 25, now: 0), isTrue);
  });

  test('stays on for a grace period after the scooter stops', () {
    update(connected: true, speed: 25, now: 0);

    expect(update(connected: true, speed: 0, now: 20000), isTrue);
    expect(
      update(connected: true, speed: 0, now: CrashArming.graceMs + 1),
      isFalse,
    );
  });

  test('a lost link keeps it on only inside the grace period', () {
    update(connected: true, speed: 25, now: 0);

    expect(update(connected: false, speed: null, now: 5000), isTrue);
    expect(update(connected: false, speed: null, now: 60000), isFalse);
  });

  test('never arms when disconnected and never moved', () {
    expect(update(connected: false, speed: null, now: 0), isFalse);
  });

  test('connected without a speed reading counts as possibly riding', () {
    expect(update(connected: true, speed: null, now: 0), isTrue);
  });
}
