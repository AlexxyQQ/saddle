import 'dart:math' as math;

import '../entities/ride_sample.dart';
import '../entities/ride_turn.dart';
import 'ride_math.dart';
import 'ride_zone.dart';

abstract final class SampleRides {
  static const List<(String, String)> _instructions = [
    ('LEFT', 'Turn left onto MG Road'),
    ('RIGHT', 'Turn right onto Ring Rd'),
    ('STRAIGHT', 'Continue on NH 48'),
    ('SLIGHT_RIGHT', 'Slight right toward Hosur Rd'),
    ('ROUNDABOUT', 'At the roundabout, take the 2nd exit'),
    ('LEFT', 'Turn left onto 100 Feet Rd'),
    ('SLIGHT_LEFT', 'Slight left onto Outer Ring Rd'),
  ];

  static List<List<RideSample>> generate({
    required DateTime today,
    required RideZone zone,
    int days = 45,
    int seed = 7,
  }) {
    final rnd = math.Random(seed);
    var meters = (17180 - days * 150) * 100.0;
    final rides = <List<RideSample>>[];
    for (var back = days; back >= 1; back--) {
      final day = RideZone.addDays(day: today, days: -back);
      final weekend = day.weekday >= DateTime.saturday;
      final starts = weekend
          ? (rnd.nextInt(3) == 0 ? [10 + rnd.nextInt(5)] : <int>[])
          : [8, 18];
      for (final hour in starts) {
        final minutes = weekend ? 35 + rnd.nextInt(40) : 18 + rnd.nextInt(14);
        final top = weekend ? 70 + rnd.nextInt(18) : 48 + rnd.nextInt(15);
        final t0 =
            zone.startOfDay(day: day) +
            Duration(hours: hour, minutes: rnd.nextInt(50)).inMilliseconds;
        final n = minutes * 60000 ~/ RideMath.sampleMs;
        var fuel = 6;
        final samples = <RideSample>[];
        for (var i = 0; i < n; i++) {
          final phase = i / n;
          final stop = rnd.nextInt(14) == 0;
          final v = stop
              ? 0
              : math.max(
                  (top * (0.55 + 0.45 * math.sin(phase * math.pi)) -
                          rnd.nextInt(10))
                      .toInt(),
                  0,
                );
          meters += v / 3.6 * RideMath.sampleMs / 1000;
          if (i == n ~/ 2 && rnd.nextInt(4) == 0) {
            fuel--;
          }
          samples.add(
            RideSample(
              t: t0 + i * RideMath.sampleMs,
              speedKmh: v,
              odometerTenths: meters ~/ 100,
              fuel: fuel,
              rangeKm: 180 - i ~/ 60,
              rpm: v == 0 ? 1400 : 2800 + v * 70,
              instantEconomy: v == 0 ? null : 38 + rnd.nextInt(16),
            ),
          );
        }
        rides.add(weekend ? _withRoute(samples: samples) : samples);
      }
    }
    return rides;
  }

  static List<RideSample> _withRoute({required List<RideSample> samples}) {
    var covered = 0.0;
    final steps = [
      for (final sample in samples)
        covered += (sample.speedKmh ?? 0) / 3.6 * RideMath.sampleMs / 1000,
    ];
    final total = covered;
    return [
      for (var i = 0; i < samples.length; i++)
        samples[i].copyWith(navLeftM: (total - steps[i]) ~/ 100 * 100),
    ];
  }

  static List<RideTurn> turnsFor({required List<RideSample> samples}) {
    final routed = samples.where((sample) => sample.navLeftM != null).toList();
    if (routed.isEmpty) {
      return const [];
    }
    final turns = <RideTurn>[];
    var nextAt = routed.first.navLeftM!;
    var k = 0;
    for (final sample in routed) {
      final left = sample.navLeftM!;
      if (left > nextAt) {
        continue;
      }
      final (maneuver, text) = _instructions[k++ % _instructions.length];
      turns.add(
        RideTurn(
          t: sample.t,
          instruction: text,
          maneuver: maneuver,
          distanceToTurnM: 400,
          distanceLeftM: left,
        ),
      );
      nextAt = left - 1500;
    }
    turns.add(
      RideTurn(
        t: routed.last.t,
        instruction: 'Arrive at destination',
        maneuver: 'DESTINATION',
        distanceToTurnM: 0,
        distanceLeftM: 0,
      ),
    );
    return turns;
  }
}
