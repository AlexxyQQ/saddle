import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/analytics/presentation/controllers/ride_replay_clock.dart';
import 'package:saddle/features/analytics/presentation/enums/ride_replay_speed.dart';

void main() {
  late RideReplayClock clock;

  setUp(
    () => clock = RideReplayClock(durationMs: 20000, speed: RideReplaySpeed.x2),
  );
  tearDown(() => clock.dispose());

  test('advances ride time by the playback speed', () {
    clock
      ..play()
      ..advance(realMs: 500);
    expect(clock.elapsedMs, 1000);

    clock
      ..changeSpeed(speed: RideReplaySpeed.x10)
      ..advance(realMs: 500);
    expect(clock.elapsedMs, 6000);
  });

  test('does not move while paused', () {
    clock.advance(realMs: 500);
    expect(clock.elapsedMs, 0);
    expect(clock.started, isFalse);
  });

  test('stops at the end and restarts from the beginning', () {
    clock
      ..changeSpeed(speed: RideReplaySpeed.x60)
      ..play()
      ..advance(realMs: 1000);
    expect(clock.elapsedMs, 20000);
    expect(clock.finished, isTrue);
    expect(clock.playing, isFalse);

    clock.play();
    expect(clock.elapsedMs, 0);
    expect(clock.playing, isTrue);
  });

  test('moves in one second steps when motion is reduced', () {
    clock
      ..play()
      ..advance(realMs: 600, stepped: true);
    expect(clock.elapsedMs, 0);
    clock.advance(realMs: 600, stepped: true);
    expect(clock.elapsedMs, 2400);
  });

  test('does not jump after a long gap between frames', () {
    clock
      ..play()
      ..advance(realMs: 60000);
    expect(clock.elapsedMs, 2000);
  });

  test('seeks within the ride and stays started at zero', () {
    clock.seek(elapsedMs: 99000);
    expect(clock.elapsedMs, 20000);
    clock.seek(elapsedMs: -1);
    expect(clock.elapsedMs, 0);
    expect(clock.started, isTrue);

    clock.reset(durationMs: 10);
    expect(clock.started, isFalse);
    expect(clock.durationMs, 10);
  });
}
