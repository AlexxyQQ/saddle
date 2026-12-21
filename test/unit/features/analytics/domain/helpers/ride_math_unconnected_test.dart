import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/analytics/domain/entities/ride_record.dart';
import 'package:saddle/features/analytics/domain/entities/ride_summary.dart';
import 'package:saddle/features/analytics/domain/enums/ride_period.dart';
import 'package:saddle/features/analytics/domain/helpers/ride_math.dart';
import 'package:saddle/features/analytics/domain/helpers/ride_zone.dart';

void main() {
  final today = DateTime.utc(2026, 12, 19);
  final start = DateTime.utc(2026, 12, 19, 9).millisecondsSinceEpoch;
  final timed = RideRecord(
    id: 1,
    demo: false,
    summary: RideSummary(
      start: start,
      end: start + 1800000,
      distanceM: 10000,
      durationS: 1800,
      movingS: 1200,
      maxSpeedKmh: 55,
      avgMovingSpeedKmh: 30,
      speedBandS: const [600, 600, 0, 0, 0],
      hourS: [for (var hour = 0; hour < 24; hour++) hour == 9 ? 1200 : 0],
    ),
  );
  final missed = RideRecord(
    id: 2,
    demo: false,
    unconnected: true,
    summary: RideSummary(
      start: start + 3600000,
      end: start + 3600000,
      distanceM: 40000,
      durationS: 0,
      movingS: 0,
      maxSpeedKmh: 0,
      avgMovingSpeedKmh: 0,
      speedBandS: const [],
      hourS: const [],
      odometerStartTenths: 100,
      odometerEndTenths: 500,
    ),
  );

  test('unconnected rides add distance and rides only', () {
    final stats = RideMath.stats(
      all: [timed, missed],
      period: RidePeriod.today,
      today: today,
      zone: RideZone.universal,
    );

    expect(stats.rides, 2);
    expect(stats.totalKm, 50);
    expect(stats.buckets.single.km, 50);
    expect(stats.avgSpeedKmh, 30);
    expect(stats.durationS, 1800);
    expect(stats.movingS, 1200);
    expect(stats.hourKm[9], 10);
    expect(stats.hourKm[10], 0);
    expect(stats.hourMinutes[9], 20);
    expect(stats.speedBandMinutes, [10, 10, 0, 0, 0]);
    expect(stats.fastestRide, timed);
    expect(stats.longestRide, missed);
  });

  test('only unconnected rides leave no fastest ride', () {
    final stats = RideMath.stats(
      all: [missed],
      period: RidePeriod.all,
      today: today,
      zone: RideZone.universal,
    );

    expect(stats.fastestRide, isNull);
    expect(stats.avgSpeedKmh, 0);
    expect(stats.hourKm.every((km) => km == 0), isTrue);
  });
}
