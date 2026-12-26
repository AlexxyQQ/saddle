import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/crash_alert/domain/enums/crash_verdict.dart';
import 'package:saddle/features/crash_alert/domain/helpers/crash_detector.dart';

void main() {
  late CrashDetector detector;

  setUp(() => detector = CrashDetector());

  void ride({required double kmh, required int from, required int to}) {
    for (var t = from; t <= to; t += 500) {
      detector.addSpeed(atMs: t, kmh: kmh);
    }
  }

  CrashVerdict run({required int until}) {
    var verdict = CrashVerdict.none;
    for (var now = 0; now <= until; now += 500) {
      verdict = detector.evaluate(nowMs: now);
      if (verdict.isFinal) {
        return verdict;
      }
    }
    return verdict;
  }

  test('pothole: a hard jolt while the scooter keeps moving is dropped', () {
    ride(kmh: 30, from: 0, to: 20000);
    detector.addImpact(atMs: 10000, peakG: 6.5);

    expect(detector.evaluate(nowMs: 10500), CrashVerdict.watching);
    expect(detector.evaluate(nowMs: 13500), CrashVerdict.keptMoving);
    expect(detector.isWatching, isFalse);
  });

  test('phone dropped while parked: no riding speed before the impact', () {
    ride(kmh: 0, from: 0, to: 20000);
    detector.addImpact(atMs: 10000, peakG: 12);

    expect(detector.evaluate(nowMs: 10500), CrashVerdict.notRiding);
  });

  test('hard braking: no impact peak, so nothing is raised', () {
    for (var t = 0; t <= 8000; t += 500) {
      detector.addSpeed(atMs: t, kmh: (40 - t / 200).clamp(0, 40));
    }
    detector.addImpact(atMs: 4000, peakG: 1.6);

    expect(detector.isWatching, isFalse);
    expect(detector.evaluate(nowMs: 9000), CrashVerdict.none);
  });

  test('crash: strong impact then the speed stays near zero', () {
    ride(kmh: 40, from: 0, to: 10000);
    detector.addImpact(atMs: 10000, peakG: 9);
    for (var t = 10500; t <= 14000; t += 500) {
      detector.addSpeed(atMs: t, kmh: 1);
    }

    expect(run(until: 14000), CrashVerdict.crash);
  });

  test('crash is not called while the scooter is still slowing down', () {
    ride(kmh: 40, from: 0, to: 10000);
    detector
      ..addImpact(atMs: 10000, peakG: 9)
      ..addSpeed(atMs: 12000, kmh: 3)
      ..addSpeed(atMs: 13000, kmh: 3);

    expect(detector.evaluate(nowMs: 13000), CrashVerdict.watching);
    detector
      ..addSpeed(atMs: 13500, kmh: 2)
      ..addSpeed(atMs: 14000, kmh: 2);
    expect(detector.evaluate(nowMs: 14000), CrashVerdict.crash);
  });

  group('lost Bluetooth link at impact', () {
    test('GPS speed after the impact still confirms the crash', () {
      ride(kmh: 38, from: 0, to: 10000);
      detector.addImpact(atMs: 10100, peakG: 7);
      for (var t = 11000; t <= 14500; t += 1000) {
        detector.addSpeed(atMs: t, kmh: 0);
      }

      expect(detector.evaluate(nowMs: 14500), CrashVerdict.crash);
    });

    test('no speed at all: a strong impact and a still phone confirm', () {
      ride(kmh: 38, from: 0, to: 10000);
      detector
        ..addImpact(atMs: 10100, peakG: 9)
        ..addMotion(atMs: 11000, deviationG: 0.01)
        ..addMotion(atMs: 12000, deviationG: 0.02)
        ..addMotion(atMs: 13000, deviationG: 0.01);

      expect(detector.evaluate(nowMs: 13200), CrashVerdict.crash);
    });

    test('no speed at all: a moderate impact is not enough on its own', () {
      ride(kmh: 38, from: 0, to: 10000);
      detector
        ..addImpact(atMs: 10100, peakG: 6)
        ..addMotion(atMs: 11000, deviationG: 0.01)
        ..addMotion(atMs: 12000, deviationG: 0.02)
        ..addMotion(atMs: 13000, deviationG: 0.01);

      expect(detector.evaluate(nowMs: 13200), CrashVerdict.watching);
      expect(detector.evaluate(nowMs: 20200), CrashVerdict.inconclusive);
    });

    test('no speed and a phone that keeps moving is not a crash', () {
      ride(kmh: 38, from: 0, to: 10000);
      detector
        ..addImpact(atMs: 10100, peakG: 9)
        ..addMotion(atMs: 11000, deviationG: 0.4)
        ..addMotion(atMs: 12000, deviationG: 0.5)
        ..addMotion(atMs: 13000, deviationG: 0.3);

      expect(detector.evaluate(nowMs: 13200), CrashVerdict.watching);
    });
  });

  test('an impact below the threshold is ignored', () {
    ride(kmh: 30, from: 0, to: 5000);
    detector.addImpact(atMs: 5000, peakG: CrashDetector.impactG - 0.1);

    expect(detector.isWatching, isFalse);
  });

  test('a speed that never settles ends as inconclusive', () {
    ride(kmh: 30, from: 0, to: 10000);
    detector.addImpact(atMs: 10000, peakG: 9);
    for (var t = 10500; t <= 20500; t += 500) {
      detector.addSpeed(atMs: t, kmh: 8);
    }

    expect(detector.evaluate(nowMs: 20500), CrashVerdict.inconclusive);
  });

  test('reset forgets a pending impact', () {
    ride(kmh: 30, from: 0, to: 10000);
    detector
      ..addImpact(atMs: 10000, peakG: 9)
      ..reset();

    expect(detector.evaluate(nowMs: 15000), CrashVerdict.none);
  });
}
