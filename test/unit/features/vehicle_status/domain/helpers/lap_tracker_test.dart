import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/enums/lap_trigger.dart';
import 'package:saddle/features/vehicle_status/domain/entities/lap_record.dart';
import 'package:saddle/features/vehicle_status/domain/helpers/lap_tracker.dart';

void main() {
  group('LapTracker', () {
    test('deduplicates repeated frames for the same lap', () {
      final tracker = LapTracker()
        ..feed(number: 1, timeCs: 6120, trigger: LapTrigger.start)
        ..feed(number: 1, timeCs: 6120, trigger: LapTrigger.start)
        ..feed(number: 1, timeCs: 6150, trigger: LapTrigger.stop)
        ..feed(number: 1, timeCs: 6150, trigger: LapTrigger.stop)
        ..feed(number: 1, timeCs: 6150, trigger: null);

      expect(tracker.laps, [const LapRecord(number: 1, timeCs: 6150)]);
    });

    test('closes the open lap when the lap number advances', () {
      final tracker = LapTracker()
        ..feed(number: 1, timeCs: 6400, trigger: LapTrigger.start)
        ..feed(number: 2, timeCs: 5980, trigger: LapTrigger.start)
        ..feed(number: 2, timeCs: 5980, trigger: LapTrigger.stop);

      expect(tracker.laps, [
        const LapRecord(number: 1, timeCs: 6400),
        const LapRecord(number: 2, timeCs: 5980),
      ]);
      final fastest = tracker.laps.reduce(
        (a, b) => a.timeCs <= b.timeCs ? a : b,
      );
      expect(fastest, const LapRecord(number: 2, timeCs: 5980));
      expect(fastest.time, const Duration(milliseconds: 59800));
    });

    test('ignores null lap numbers and zero-time laps', () {
      final tracker = LapTracker()
        ..feed(number: null, timeCs: 5000, trigger: LapTrigger.stop)
        ..feed(number: 1, timeCs: 0, trigger: LapTrigger.start)
        ..feed(number: 1, timeCs: 0, trigger: LapTrigger.stop)
        ..feed(number: 2, timeCs: null, trigger: LapTrigger.stop);

      expect(tracker.laps, isEmpty);
    });

    test('allows reopening the same lap number on a fresh start trigger', () {
      final tracker = LapTracker()
        ..feed(number: 1, timeCs: 6200, trigger: LapTrigger.start)
        ..feed(number: 1, timeCs: 6200, trigger: LapTrigger.stop)
        ..feed(number: 1, timeCs: 5900, trigger: LapTrigger.start)
        ..feed(number: 1, timeCs: 5900, trigger: LapTrigger.stop);

      expect(tracker.laps, [
        const LapRecord(number: 1, timeCs: 6200),
        const LapRecord(number: 1, timeCs: 5900),
      ]);
    });

    test('reset clears recorded laps and closed lap memory', () {
      final tracker = LapTracker()
        ..feed(number: 1, timeCs: 6100, trigger: LapTrigger.start)
        ..feed(number: 1, timeCs: 6100, trigger: LapTrigger.stop)
        ..reset()
        ..feed(number: 1, timeCs: 6050, trigger: LapTrigger.stop);

      expect(tracker.laps, [const LapRecord(number: 1, timeCs: 6050)]);
    });
  });
}
