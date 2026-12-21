import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/analytics/domain/entities/chart_point.dart';
import 'package:saddle/features/analytics/domain/entities/motion_span.dart';
import 'package:saddle/features/analytics/domain/entities/ride_record.dart';
import 'package:saddle/features/analytics/domain/entities/ride_sample.dart';
import 'package:saddle/features/analytics/domain/entities/ride_track.dart';
import 'package:saddle/features/analytics/domain/entities/route_point.dart';
import 'package:saddle/features/analytics/domain/enums/distance_source.dart';
import 'package:saddle/features/analytics/domain/enums/ride_period.dart';
import 'package:saddle/features/analytics/domain/helpers/ride_math.dart';
import 'package:saddle/features/analytics/domain/helpers/ride_zone.dart';
import 'package:saddle/features/analytics/domain/helpers/sample_rides.dart';

void main() {
  test('odometer and route deltas across a gap do not add distance', () {
    const samples = [
      RideSample(t: 0, speedKmh: 36, odometerTenths: 10, navLeftM: 500),
      RideSample(t: 30001, speedKmh: 36, odometerTenths: 12, navLeftM: 300),
    ];
    final summary = RideMath.summarize(
      samples: samples,
      zone: RideZone.universal,
    )!;
    expect(summary.distanceM, 0);
    expect(summary.movingS, 0);
    expect(RideMath.distanceSeries(samples: samples).last.value, 0);
  });
  const zone = RideZone.universal;
  final today = DateTime.utc(2026, 11, 3);
  final start = DateTime.utc(2026, 11, 3, 8).millisecondsSinceEpoch;
  List<RideSample> steady(int speed, {int daysAgo = 0}) => List.generate(
    121,
    (i) => RideSample(
      t: start - daysAgo * 86400000 + i * 5000,
      speedKmh: speed,
      odometerTenths: 17180 + speed * i * 5 ~/ 360,
      fuel: 6 - i ~/ 100,
      instantEconomy: 45,
    ),
  );
  final samples = steady(36);
  RideRecord record(int id, int days, int speed) => RideRecord(
    id: id,
    demo: false,
    summary: RideMath.summarize(
      samples: steady(speed, daysAgo: days),
      zone: zone,
    )!,
  );
  final records = [
    record(1, 0, 36),
    record(2, 1, 60),
    record(3, 3, 36),
    record(4, 9, 36),
  ];
  test('steady speed produces distance, moving averages and time bands', () {
    final s = records.first.summary;
    expect(s.distanceKm, closeTo(6, .15));
    expect(s.durationS, 600);
    expect(s.movingS, 600);
    expect(s.maxSpeedKmh, 36);
    expect(s.avgMovingSpeedKmh, closeTo(36, 2));
    expect(s.avgEconomy, 45);
    expect(s.fuelUsed, 1);
    expect(s.speedBandS, [0, 600, 0, 0, 0]);
    expect(s.hourS[8], 600);
  });
  test('stationary intervals and gaps do not count as movement', () {
    final ride = [
      for (var i = 0; i <= 12; i++) RideSample(t: i * 5000, speedKmh: 0),
      for (var i = 0; i <= 12; i++)
        RideSample(t: 600000 + i * 5000, speedKmh: 40),
    ];
    final s = RideMath.summarize(samples: ride, zone: zone)!;
    expect(s.movingS, 60);
    expect(s.durationS, 660);
  });
  test('backwards, stalled and missing odometers use speed', () {
    for (final reading in <int? Function(int)>[
      (i) => 20000 - i,
      (i) => 17180,
      (i) => null,
    ]) {
      final s = RideMath.summarize(
        samples: [
          for (final (i, p) in samples.indexed)
            p.copyWith(odometerTenths: reading(i)),
        ],
        zone: zone,
      )!;
      expect(s.distanceKm, closeTo(6, .1));
      expect(s.source, DistanceSource.speed);
    }
  });
  test('without a route distance comes from the odometer', () {
    final s = records.first.summary;
    expect(s.source, DistanceSource.odometer);
    expect(s.mapsM, 0);
    expect(s.odometerM, s.distanceM);
    expect(s.navigatedS, 0);
  });
  test('route progress and odometer cover separate intervals', () {
    final s = RideMath.summarize(
      samples: [
        for (final (i, p) in samples.indexed)
          i <= 60 ? p.copyWith(navLeftM: 3000 - i * 50) : p,
      ],
      zone: zone,
    )!;
    expect(s.mapsM, 3000);
    expect(s.odometerM, closeTo(3000, 150));
    expect(s.distanceKm, closeTo(6, .15));
    expect(s.navigatedS, 300);
    expect(s.source, DistanceSource.maps);
  });
  test('reroute increase does not count as progress', () {
    final s = RideMath.summarize(
      samples: [
        for (final (i, p) in samples.indexed)
          p.copyWith(navLeftM: i < 60 ? 6000 - i * 50 : 9000 - (i - 60) * 50),
      ],
      zone: zone,
    )!;
    expect(s.distanceKm, closeTo(6, .2));
    expect(s.mapsM, inInclusiveRange(5900, 6000));
  });
  test('distance series starts at zero and ends at ride distance', () {
    final series = RideMath.distanceSeries(samples: samples);
    expect(series.first.value, 0);
    expect(series.last.value, closeTo(6, .15));
  });
  final history = SampleRides.generate(today: today, zone: zone);
  test('sample routes end with a destination', () {
    final route = history.firstWhere((s) => s.any((p) => p.navLeftM != null));
    expect(SampleRides.turnsFor(samples: route).last.maneuver, 'DESTINATION');
    expect(
      RideMath.summarize(samples: route, zone: zone)!.source,
      DistanceSource.maps,
    );
  });
  test('empty and tiny rides and exact retention thresholds', () {
    expect(RideMath.summarize(samples: [], zone: zone), isNull);
    final tiny = RideMath.summarize(
      samples: const [
        RideSample(t: 0, speedKmh: 0),
        RideSample(t: 5000, speedKmh: 0),
      ],
      zone: zone,
    )!;
    expect(RideMath.worthKeeping(summary: tiny), isFalse);
    expect(
      RideMath.worthKeeping(
        summary: tiny.copyWith(distanceM: 199, movingS: 59),
      ),
      isFalse,
    );
    for (final s in [
      tiny.copyWith(distanceM: 200),
      tiny.copyWith(movingS: 60),
      records.first.summary,
    ]) {
      expect(RideMath.worthKeeping(summary: s), isTrue);
    }
  });
  test('week compares preceding week and identifies records', () {
    final s = RideMath.stats(
      all: records,
      period: RidePeriod.week,
      today: today,
      zone: zone,
    );
    expect(s.rides, 3);
    expect(s.buckets.length, 7);
    expect(s.buckets.last.start, today);
    expect(s.totalKm, closeTo(22, .5));
    expect(s.previousKm, closeTo(6, .2));
    expect(s.change, greaterThan(2.5));
    expect(s.topSpeedKmh, 60);
    expect(s.fastestRide?.id, 2);
    expect(s.activeDays, 3);
    expect(s.longestStreakDays, 2);
    expect(s.weekdayKm.length, 7);
    expect(s.hourMinutes.length, 24);
    expect(s.hourMinutes[8], 30);
  });
  test('today compares yesterday and splits distance by hour', () {
    final s = RideMath.stats(
      all: records,
      period: RidePeriod.today,
      today: today,
      zone: zone,
    );
    expect(s.rides, 1);
    expect(s.totalKm, closeTo(6, .2));
    expect(s.previousKm, closeTo(10, .3));
    expect(s.hourKm.length, 24);
    expect(s.hourKm.reduce((a, b) => a + b), s.totalKm);
    expect(s.hourKm[8], s.totalKm);
  });
  test('year and all time use monthly buckets', () {
    final rides = [records.first, record(2, 70, 36)];
    final year = RideMath.stats(
      all: rides,
      period: RidePeriod.year,
      today: today,
      zone: zone,
    );
    expect(year.buckets.length, 12);
    expect(year.buckets.every((b) => b.monthly), isTrue);
    final all = RideMath.stats(
      all: rides,
      period: RidePeriod.all,
      today: today,
      zone: zone,
    );
    expect(all.previousKm, isNull);
    expect(all.buckets.length, 4);
    expect(all.totalKm, closeTo(12, .3));
  });
  test('streaks end at gaps', () {
    expect(RideMath.longestStreak(sortedDays: []), 0);
    expect(
      RideMath.longestStreak(
        sortedDays: [
          for (final i in [1, 2, 3, 6]) DateTime.utc(2026, 1, i),
        ],
      ),
      3,
    );
  });
  test('downsampling keeps the shape and preserves short inputs', () {
    final pts = List.generate(
      1000,
      (i) => ChartPoint(t: i, value: i.toDouble()),
    );
    final out = RideMath.downsample(points: pts, maxPoints: 100);
    expect(out.length, 100);
    expect(out.first.value, lessThan(10));
    expect(out.last.value, greaterThan(990));
    expect(
      RideMath.downsample(points: pts.sublist(0, 5), maxPoints: 100),
      pts.take(5),
    );
  });
  test('sample history has plausible volume, mileage and speed', () {
    final rides = [
      for (final (id, s) in history.indexed)
        RideRecord(
          id: id,
          demo: true,
          summary: RideMath.summarize(samples: s, zone: zone)!,
        ),
    ];
    final month = RideMath.stats(
      all: rides,
      period: RidePeriod.month,
      today: today,
      zone: zone,
    );
    expect(rides.length, greaterThan(40));
    expect(month.totalKm, greaterThan(100));
    expect(month.topSpeedKmh, inInclusiveRange(60, 90));
  });
  for (final (name, bars, interval, value) in [
    ('wake-up', <int?>[0, 5, 5, 5, 4, 4], 60000, 1),
    ('wobble', <int?>[5, 5, 4, 5, 5, 5], 5000, 0),
    ('no level', <int?>[null, 0, null], 60000, null),
  ]) {
    test('fuel gauge $name', () {
      expect(
        RideMath.fuelDrop(
          samples: [
            for (final (i, b) in bars.indexed)
              RideSample(t: i * interval, fuel: b),
          ],
        ),
        value,
      );
    });
  }
  test('trip ignores resets and meter switches', () {
    expect(
      RideMath.tripCoveredTenths(
        samples: [
          for (final (i, v) in [100, 101, 103, 0, 2, 900, 901].indexed)
            RideSample(t: i * 30000, tripTenths: v),
        ],
      ),
      6,
    );
  });
  test('stationary trip meter gives no distance', () {
    expect(
      RideMath.tripCoveredTenths(
        samples: List.generate(
          4,
          (i) => RideSample(t: i * 5000, tripTenths: 0),
        ),
      ),
      isNull,
    );
  });
  test('motion spans merge stops and gaps', () {
    expect(
      RideMath.motionSpans(
        samples: [
          for (final (t, v) in [
            (0, 30),
            (5000, 30),
            (10000, 0),
            (15000, 0),
            (20000, 40),
            (90000, 40),
          ])
            RideSample(t: t, speedKmh: v),
        ],
      ),
      const [
        MotionSpan(from: 0, to: 10000, moving: true),
        MotionSpan(from: 10000, to: 90000, moving: false),
      ],
    );
  });
  test('RPM bands only count running intervals', () {
    expect(
      RideMath.rpmBandMinutes(
        samples: [
          for (final (i, rpm) in [1500, 2500, 0, 2500].indexed)
            RideSample(t: i * 30000, rpm: rpm),
        ],
      ),
      [.5, .5, 0, 0, 0],
    );
  });
  test('economy averages moving readings in each speed band', () {
    expect(
      RideMath.economyBySpeedBand(
        samples: const [
          RideSample(t: 0, speedKmh: 25, instantEconomy: 40),
          RideSample(t: 5000, speedKmh: 30, instantEconomy: 50),
          RideSample(t: 10000, speedKmh: 0, instantEconomy: 90),
        ],
      ),
      [0, 45, 0, 0, 0],
    );
  });

  group('GPS track distance', () {
    const samples = [
      RideSample(t: 0, speedKmh: 36, odometerTenths: 10),
      RideSample(t: 5000, speedKmh: 36, odometerTenths: 10),
      RideSample(t: 10000, speedKmh: 36, odometerTenths: 11),
    ];
    RideTrack track({required int from, required int to}) => RideTrack(
      points: [
        RoutePoint(t: from, latitude: 27.7, longitude: 85.3, speedKmh: 36),
        RoutePoint(t: to, latitude: 27.701, longitude: 85.3, speedKmh: 36),
      ],
      distanceM: 111.2,
    );

    test('a track covering the ride sets the distance and source', () {
      final summary = RideMath.summarize(
        samples: samples,
        zone: RideZone.universal,
        track: track(from: 500, to: 10000),
      )!;
      expect(summary.distanceM, 111);
      expect(summary.gpsM, 111);
      expect(summary.source, DistanceSource.gps);
    });

    test('a track covering too little of the ride is ignored', () {
      final summary = RideMath.summarize(
        samples: samples,
        zone: RideZone.universal,
        track: track(from: 8000, to: 10000),
      )!;
      expect(summary.gpsM, 0);
      expect(summary.source, isNot(DistanceSource.gps));
    });
  });
}
