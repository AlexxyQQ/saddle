import 'dart:math' as math;

import '../entities/chart_point.dart';
import '../entities/motion_span.dart';
import '../entities/period_stats.dart';
import '../entities/ride_bucket.dart';
import '../entities/ride_record.dart';
import '../entities/ride_sample.dart';
import '../entities/ride_summary.dart';
import '../entities/ride_track.dart';
import '../enums/ride_period.dart';
import 'ride_zone.dart';

abstract final class RideMath {
  static const int sampleMs = 5000;
  static const int movingKmh = 3;
  static const int maxGapMs = 30000;
  static const int fuelSettleMs = 60000;
  static const double trackCoverage = 0.75;
  static const List<int> speedBands = [0, 20, 40, 60, 80];
  static const List<int> rpmBands = [0, 2000, 4000, 6000, 8000];

  static int band({required int speed}) =>
      math.max(speedBands.lastIndexWhere((bound) => speed >= bound), 0);

  static List<RideSample> sorted({required List<RideSample> samples}) =>
      [...samples]..sort((a, b) => a.t.compareTo(b.t));

  static List<MotionSpan> motionSpans({required List<RideSample> samples}) {
    final s = sorted(samples: samples);
    final out = <MotionSpan>[];
    for (var i = 1; i < s.length; i++) {
      final a = s[i - 1];
      final b = s[i];
      final moving = (a.speedKmh ?? 0) >= movingKmh && b.t - a.t <= maxGapMs;
      if (out.isNotEmpty && out.last.moving == moving) {
        out[out.length - 1] = out.last.copyWith(to: b.t);
      } else {
        out.add(MotionSpan(from: a.t, to: b.t, moving: moving));
      }
    }
    return out;
  }

  static List<double> rpmBandMinutes({required List<RideSample> samples}) {
    final minutes = List<double>.filled(rpmBands.length, 0);
    final s = sorted(samples: samples);
    for (var i = 1; i < s.length; i++) {
      final a = s[i - 1];
      final b = s[i];
      final rpm = a.rpm;
      if (rpm == null || rpm <= 0) {
        continue;
      }
      if (b.t - a.t <= maxGapMs) {
        minutes[rpmBands.lastIndexWhere((bound) => rpm >= bound)] +=
            (b.t - a.t) / 60000;
      }
    }
    return minutes;
  }

  static List<double> economyBySpeedBand({required List<RideSample> samples}) {
    final moving = samples.where(
      (s) => (s.speedKmh ?? 0) >= movingKmh && (s.instantEconomy ?? 0) > 0,
    );
    return [
      for (var i = 0; i < speedBands.length; i++)
        _average(
          moving
              .where((s) => band(speed: s.speedKmh!) == i)
              .map((s) => s.instantEconomy!.toDouble())
              .toList(),
        ),
    ];
  }

  static RideSummary? summarize({
    required List<RideSample> samples,
    required RideZone zone,
    RideTrack? track,
  }) {
    final s = sorted(samples: samples);
    if (s.isEmpty) {
      return null;
    }
    var mapsM = 0.0;
    var restSpeedM = 0.0;
    var restOdoTenths = 0;
    var restOdoSeen = false;
    var movingS = 0.0;
    var navigatedS = 0.0;
    final bands = List<double>.filled(speedBands.length, 0);
    final hours = List<double>.filled(24, 0);
    for (var i = 1; i < s.length; i++) {
      final a = s[i - 1];
      final b = s[i];
      final dtMs = b.t - a.t;
      if (dtMs <= 0 || dtMs > maxGapMs) {
        continue;
      }
      final dt = dtMs / 1000;
      final speed = a.speedKmh;
      final v = speed != null && speed >= movingKmh ? speed : null;
      if (v != null) {
        movingS += dt;
        bands[band(speed: v)] += dt;
        hours[zone.at(ms: a.t).hour] += dt;
      }
      final drop = navDrop(a: a, b: b, dtMs: dtMs);
      if (drop != null) {
        mapsM += drop;
        navigatedS += dt;
        continue;
      }
      if (v != null) {
        restSpeedM += v / 3.6 * dt;
      }
      final fromOdo = a.odometerTenths;
      final toOdo = b.odometerTenths;
      if (fromOdo != null && toOdo != null) {
        restOdoTenths += toOdo - fromOdo;
        restOdoSeen = true;
      }
    }
    final odoM = restOdoSeen ? restOdoTenths * 100 : null;
    final plausible =
        odoM != null &&
        odoM >= 0 &&
        odoM <= restSpeedM * 2 + 1000 &&
        odoM >= restSpeedM / 2 - 1000;
    final restOdometerM = plausible ? odoM : 0;
    final restSpeed = plausible ? 0 : restSpeedM.toInt();
    final gpsM = trackDistanceM(track: track, durationMs: s.last.t - s.first.t);
    final distanceM = gpsM ?? mapsM.toInt() + restOdometerM + restSpeed;
    final odoStart = s
        .map((sample) => sample.odometerTenths)
        .whereType<int>()
        .firstOrNull;
    final odoEnd = s
        .map((sample) => sample.odometerTenths)
        .whereType<int>()
        .lastOrNull;
    final instant = s
        .map((sample) => sample.instantEconomy)
        .whereType<int>()
        .where((e) => e > 0)
        .map((e) => e.toDouble())
        .toList();
    final eco = instant.isNotEmpty
        ? _average(instant)
        : s
              .map((sample) => sample.averageEconomy)
              .whereType<int>()
              .where((e) => e > 0)
              .lastOrNull
              ?.toDouble();
    return RideSummary(
      start: s.first.t,
      end: s.last.t,
      distanceM: distanceM,
      durationS: (s.last.t - s.first.t) ~/ 1000,
      movingS: movingS.toInt(),
      maxSpeedKmh: s.map((sample) => sample.speedKmh ?? 0).reduce(math.max),
      avgMovingSpeedKmh: movingS > 0 ? distanceM / 1000 / (movingS / 3600) : 0,
      avgEconomy: eco,
      fuelUsed: fuelDrop(samples: s),
      odometerStartTenths: odoStart,
      odometerEndTenths: odoEnd,
      speedBandS: bands.map((value) => value.toInt()).toList(),
      hourS: hours.map((value) => value.toInt()).toList(),
      mapsM: mapsM.toInt(),
      odometerM: restOdometerM,
      speedM: restSpeed,
      navigatedS: navigatedS.toInt(),
      gpsM: gpsM ?? 0,
    );
  }

  static int? trackDistanceM({
    required RideTrack? track,
    required int durationMs,
  }) {
    if (track == null || durationMs <= 0 || track.distanceM < 1) {
      return null;
    }
    return track.spanMs >= durationMs * trackCoverage
        ? track.distanceM.round()
        : null;
  }

  static int? fuelDrop({required List<RideSample> samples}) {
    final s = sorted(
      samples: samples.where((sample) => (sample.fuel ?? 0) > 0).toList(),
    );
    if (s.isEmpty) {
      return null;
    }
    final start = _usual(
      s.where((sample) => sample.t <= s.first.t + fuelSettleMs),
    );
    final end = _usual(
      s.where((sample) => sample.t >= s.last.t - fuelSettleMs),
    );
    return math.max(start - end, 0);
  }

  static int? tripCoveredTenths({required List<RideSample> samples}) {
    final s = sorted(
      samples: samples.where((sample) => sample.tripTenths != null).toList(),
    );
    var covered = 0;
    for (var i = 1; i < s.length; i++) {
      final a = s[i - 1];
      final b = s[i];
      final step = b.tripTenths! - a.tripTenths!;
      if (step > 0 && step * 100 <= 60 * (b.t - a.t) ~/ 1000 + 100) {
        covered += step;
      }
    }
    return covered > 0 ? covered : null;
  }

  static int? navDrop({
    required RideSample a,
    required RideSample b,
    required int dtMs,
  }) {
    final from = a.navLeftM;
    final to = b.navLeftM;
    if (from == null || to == null || dtMs > maxGapMs) {
      return null;
    }
    final drop = from - to;
    return drop >= 0 && drop <= 60 * dtMs ~/ 1000 + 100 ? drop : null;
  }

  static List<ChartPoint> distanceSeries({required List<RideSample> samples}) {
    final s = sorted(samples: samples);
    if (s.isEmpty) {
      return const [];
    }
    var m = 0.0;
    final out = [ChartPoint(t: s.first.t, value: 0)];
    for (var i = 1; i < s.length; i++) {
      final a = s[i - 1];
      final b = s[i];
      final dtMs = b.t - a.t;
      if (dtMs <= 0 || dtMs > maxGapMs) {
        out.add(ChartPoint(t: b.t, value: m / 1000));
        continue;
      }
      final fromOdo = a.odometerTenths;
      final toOdo = b.odometerTenths;
      final odo = fromOdo != null && toOdo != null
          ? (toOdo - fromOdo) * 100
          : null;
      final drop = navDrop(a: a, b: b, dtMs: dtMs);
      if (drop != null) {
        m += drop;
      } else if (odo != null && odo >= 0 && odo <= 60 * dtMs ~/ 1000 + 100) {
        m += odo;
      } else if ((a.speedKmh ?? 0) >= movingKmh) {
        m += (a.speedKmh ?? 0) / 3.6 * dtMs / 1000;
      }
      out.add(ChartPoint(t: b.t, value: m / 1000));
    }
    return out;
  }

  static List<ChartPoint> speedSeries({required List<RideSample> samples}) => [
    for (final sample in sorted(samples: samples))
      if (sample.speedKmh case final speed?)
        ChartPoint(t: sample.t, value: speed.toDouble()),
  ];

  static bool worthKeeping({required RideSummary summary}) =>
      summary.distanceM >= 200 || summary.movingS >= 60;

  static PeriodStats stats({
    required List<RideRecord> all,
    required RidePeriod period,
    required DateTime today,
    required RideZone zone,
  }) {
    DateTime day(RideRecord ride) => zone.day(ms: ride.summary.start);
    final days = period.days;
    final firstDay = days == null
        ? (all.isEmpty
              ? today
              : all.map(day).reduce((a, b) => a.isBefore(b) ? a : b))
        : RideZone.addDays(day: today, days: -(days - 1));
    final rides = all
        .where(
          (ride) => !day(ride).isBefore(firstDay) && !day(ride).isAfter(today),
        )
        .toList();
    double km(Iterable<RideRecord> list) =>
        list.fold<double>(0, (sum, ride) => sum + ride.summary.distanceKm);
    final previousKm = days == null
        ? null
        : km(
            all.where((ride) {
              final d = day(ride);
              return !d.isBefore(
                    RideZone.addDays(day: firstDay, days: -days),
                  ) &&
                  d.isBefore(firstDay);
            }),
          );
    final List<RideBucket> buckets;
    if (period.monthly) {
      final last = RideZone.month(day: today);
      var month = period == RidePeriod.year
          ? RideZone.addMonths(month: last, months: -11)
          : RideZone.month(day: firstDay);
      final months = <DateTime>[];
      while (!month.isAfter(last)) {
        months.add(month);
        month = RideZone.addMonths(month: month, months: 1);
      }
      buckets = [
        for (final m in months)
          RideBucket(
            start: m,
            monthly: true,
            km: km(rides.where((ride) => RideZone.month(day: day(ride)) == m)),
          ),
      ];
    } else {
      buckets = [];
      for (
        var d = firstDay;
        !d.isAfter(today);
        d = RideZone.addDays(day: d, days: 1)
      ) {
        buckets.add(
          RideBucket(
            start: d,
            monthly: false,
            km: km(rides.where((ride) => day(ride) == d)),
          ),
        );
      }
    }
    final timed = rides.where((ride) => !ride.unconnected).toList();
    final moving = rides.fold<int>(
      0,
      (sum, ride) => sum + ride.summary.movingS,
    );
    final total = km(rides);
    final ecoRides = rides
        .where(
          (ride) =>
              ride.summary.avgEconomy != null && ride.summary.distanceM > 0,
        )
        .toList();
    final activeDays = rides.map(day).toSet().toList()..sort();
    final fuel = rides.map((ride) => ride.summary.fuelUsed).whereType<int>();
    return PeriodStats(
      rides: rides.length,
      totalKm: total,
      previousKm: previousKm,
      durationS: rides.fold<int>(
        0,
        (sum, ride) => sum + ride.summary.durationS,
      ),
      movingS: moving,
      avgSpeedKmh: moving > 0 ? km(timed) / (moving / 3600) : 0,
      topSpeedKmh: rides.isEmpty
          ? 0
          : rides.map((ride) => ride.summary.maxSpeedKmh).reduce(math.max),
      avgEconomy: ecoRides.isEmpty
          ? null
          : ecoRides.fold<double>(
                  0,
                  (sum, ride) =>
                      sum + ride.summary.avgEconomy! * ride.summary.distanceM,
                ) /
                ecoRides.fold<double>(
                  0,
                  (sum, ride) => sum + ride.summary.distanceM,
                ),
      fuelUsed: fuel.isEmpty ? null : fuel.reduce((a, b) => a + b),
      buckets: buckets,
      weekdayKm: [
        for (
          var weekday = DateTime.monday;
          weekday <= DateTime.sunday;
          weekday++
        )
          km(rides.where((ride) => day(ride).weekday == weekday)),
      ],
      hourMinutes: [
        for (var h = 0; h < 24; h++)
          rides.fold<double>(
                0,
                (sum, ride) => sum + _at(ride.summary.hourS, h),
              ) /
              60,
      ],
      hourKm: hourKm(
        rides: timed.map((ride) => ride.summary).toList(),
        zone: zone,
      ),
      speedBandMinutes: [
        for (var b = 0; b < speedBands.length; b++)
          rides.fold<double>(
                0,
                (sum, ride) => sum + _at(ride.summary.speedBandS, b),
              ) /
              60,
      ],
      longestRide: _maxBy(rides, (ride) => ride.summary.distanceM),
      fastestRide: _maxBy(timed, (ride) => ride.summary.maxSpeedKmh),
      bestEconomyRide: _maxBy(
        ecoRides.where((ride) => ride.summary.distanceM >= 1000),
        (ride) => ride.summary.avgEconomy!,
      ),
      activeDays: activeDays.length,
      longestStreakDays: longestStreak(sortedDays: activeDays),
    );
  }

  static List<double> hourKm({
    required List<RideSummary> rides,
    required RideZone zone,
  }) {
    final out = List<double>.filled(24, 0);
    for (final ride in rides) {
      final moving = ride.hourS.fold<int>(0, (sum, sec) => sum + sec);
      if (moving > 0) {
        for (var h = 0; h < ride.hourS.length && h < 24; h++) {
          out[h] += ride.distanceKm * ride.hourS[h] / moving;
        }
      } else {
        out[zone.at(ms: ride.start).hour] += ride.distanceKm;
      }
    }
    return out;
  }

  static int longestStreak({required List<DateTime> sortedDays}) {
    var best = 0;
    var run = 0;
    DateTime? previous;
    for (final day in sortedDays) {
      run = previous != null && day == RideZone.addDays(day: previous, days: 1)
          ? run + 1
          : 1;
      best = math.max(best, run);
      previous = day;
    }
    return best;
  }

  static List<ChartPoint> downsample({
    required List<ChartPoint> points,
    required int maxPoints,
  }) {
    if (points.length <= maxPoints || maxPoints < 2) {
      return points;
    }
    final size = points.length / maxPoints;
    return [
      for (var i = 0; i < maxPoints; i++)
        _slicePoint(
          points.sublist(
            (i * size).toInt(),
            math.max(
              math.min(((i + 1) * size).toInt(), points.length),
              (i * size).toInt() + 1,
            ),
          ),
        ),
    ];
  }

  static ChartPoint _slicePoint(List<ChartPoint> slice) => ChartPoint(
    t: slice[slice.length ~/ 2].t,
    value: slice.fold<double>(0, (sum, p) => sum + p.value) / slice.length,
  );

  static int _usual(Iterable<RideSample> part) {
    final counts = <int, int>{};
    for (final sample in part) {
      counts.update(sample.fuel!, (count) => count + 1, ifAbsent: () => 1);
    }
    var best = counts.entries.first;
    for (final entry in counts.entries) {
      if (entry.value > best.value) {
        best = entry;
      }
    }
    return best.key;
  }

  static double _average(List<double> values) => values.isEmpty
      ? 0
      : values.fold<double>(0, (sum, value) => sum + value) / values.length;

  static int _at(List<int> values, int index) =>
      index < values.length ? values[index] : 0;

  static RideRecord? _maxBy(
    Iterable<RideRecord> rides,
    num Function(RideRecord ride) key,
  ) {
    RideRecord? best;
    for (final ride in rides) {
      if (best == null || key(ride) > key(best)) {
        best = ride;
      }
    }
    return best;
  }
}
