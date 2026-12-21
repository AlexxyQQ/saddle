import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/entities/range_estimate.dart';
import 'package:saddle/core/services/vehicle/domain/enums/range_source.dart';
import 'package:saddle/features/dashboard/presentation/enums/range_tone.dart';
import 'package:saddle/features/dashboard/presentation/models/range_reading.dart';
import 'package:saddle/features/dashboard/presentation/models/range_smoother.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 5, 9);
  RangeReading cluster(int km, {double? fraction}) =>
      RangeReading(km: km, source: RangeSource.cluster, fraction: fraction);
  RangeReading estimated(int km, {RangeSource? source}) =>
      RangeReading(km: km, source: source ?? RangeSource.profile);
  RangeSmoother seeded(RangeReading reading) =>
      const RangeSmoother().feed(next: reading, now: t0);

  group('RangeSmoother', () {
    test('shows the first reading immediately', () {
      final smoother = seeded(cluster(142));
      expect(smoother.shown?.km, 142);
      expect(smoother.settling, isFalse);
    });

    test('clears when the estimate disappears', () {
      final smoother = seeded(
        cluster(142),
      ).feed(next: null, now: t0.add(const Duration(seconds: 1)));
      expect(smoother.shown, isNull);
      expect(smoother.settling, isFalse);
    });

    test('ignores an identical cluster reading', () {
      final smoother = seeded(cluster(142)).feed(next: cluster(142), now: t0);
      expect(smoother.shown?.km, 142);
      expect(smoother.settling, isFalse);
    });

    test('holds a one km change until it has persisted', () {
      final first = seeded(
        cluster(142),
      ).feed(next: cluster(141), now: t0.add(const Duration(seconds: 1)));
      expect(first.shown?.km, 142);
      expect(first.pending?.km, 141);
      final early = first.feed(
        next: cluster(141),
        now: t0.add(const Duration(milliseconds: 2000)),
      );
      expect(early.shown?.km, 142);
      final settled = first.feed(
        next: cluster(141),
        now: t0.add(const Duration(milliseconds: 2600)),
      );
      expect(settled.shown?.km, 141);
      expect(settled.settling, isFalse);
    });

    test('a flickering reading never reaches the display', () {
      var smoother = seeded(estimated(120));
      var now = t0;
      for (final km in [157, 120, 157, 120, 157, 120]) {
        now = now.add(const Duration(milliseconds: 400));
        smoother = smoother.feed(next: estimated(km), now: now);
        expect(smoother.shown?.km, 120);
      }
    });

    test('a candidate that changes restarts the hold', () {
      final first = seeded(
        estimated(120),
      ).feed(next: estimated(150), now: t0.add(const Duration(seconds: 1)));
      final second = first.feed(
        next: estimated(90),
        now: t0.add(const Duration(seconds: 2)),
      );
      expect(second.pending?.km, 90);
      expect(second.pendingSince, t0.add(const Duration(seconds: 2)));
      final premature = second.feed(
        next: estimated(90),
        now: t0.add(const Duration(milliseconds: 3000)),
      );
      expect(premature.shown?.km, 120);
    });

    test('counts an estimate down one km at a time', () {
      final pending = seeded(
        estimated(100),
      ).feed(next: estimated(99), now: t0.add(const Duration(seconds: 9)));
      expect(pending.shown?.km, 100);
      final settled = pending.feed(
        next: estimated(99),
        now: t0.add(const Duration(seconds: 11)),
      );
      expect(settled.shown?.km, 99);
    });

    test('a different source is held like any other change', () {
      final smoother = seeded(
        cluster(100),
      ).feed(next: estimated(100), now: t0.add(const Duration(seconds: 1)));
      expect(smoother.shown?.source, RangeSource.cluster);
      final settled = smoother.feed(
        next: estimated(100),
        now: t0.add(const Duration(seconds: 3)),
      );
      expect(settled.shown?.source, RangeSource.profile);
    });

    test('a wobble back to the shown value cancels the pending change', () {
      final smoother = seeded(
        estimated(120),
      ).feed(next: estimated(157), now: t0.add(const Duration(seconds: 1)));
      final back = smoother.feed(
        next: estimated(120),
        now: t0.add(const Duration(seconds: 1)),
      );
      expect(back.settling, isFalse);
      expect(back.shown?.km, 120);
    });

    test('settle commits the pending reading', () {
      final smoother = seeded(
        estimated(120),
      ).feed(next: estimated(157), now: t0.add(const Duration(seconds: 1)));
      expect(smoother.settle().shown?.km, 157);
      expect(smoother.settle().settling, isFalse);
      expect(seeded(cluster(5)).settle().shown?.km, 5);
    });

    test('adopts a fuel fraction that arrives later', () {
      final smoother = seeded(
        cluster(100),
      ).feed(next: cluster(100, fraction: .5), now: t0);
      expect(smoother.shown?.fraction, .5);
    });

    test('a shorter hold commits sooner', () {
      final pending = seeded(
        cluster(100),
      ).feed(next: cluster(90), now: t0.add(const Duration(seconds: 1)));
      final settled = pending.feed(
        next: cluster(90),
        now: t0.add(const Duration(seconds: 1, milliseconds: 100)),
        hold: const Duration(milliseconds: 50),
      );
      expect(settled.shown?.km, 90);
    });
  });

  group('RangeTone', () {
    test('is normal above the low threshold', () {
      expect(RangeTone.of(km: 26), RangeTone.normal);
      expect(RangeTone.of(km: 142).isAlert, isFalse);
    });

    test('turns low at the low threshold', () {
      expect(RangeTone.of(km: 25), RangeTone.low);
      expect(RangeTone.of(km: 11), RangeTone.low);
    });

    test('turns danger at ten km and below', () {
      expect(RangeTone.of(km: 10), RangeTone.danger);
      expect(RangeTone.of(km: 0), RangeTone.danger);
      expect(RangeTone.danger.isAlert, isTrue);
    });
  });

  group('RangeReading', () {
    test('clamps the fuel fraction and flags estimates', () {
      final reading = RangeReading.from(
        estimate: const RangeEstimate(km: 30, source: RangeSource.fuelLog),
        fraction: 1.4,
      );
      expect(reading.fraction, 1);
      expect(reading.isEstimated, isTrue);
      expect(cluster(30).isEstimated, isFalse);
    });
  });
}
