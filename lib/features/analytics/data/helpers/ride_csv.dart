import '../../domain/entities/ride_record.dart';
import '../../domain/helpers/ride_zone.dart';

abstract final class RideCsv {
  static const String header =
      'start,end,distance_km,duration_min,moving_min,avg_speed_kmh,'
      'max_speed_kmh,avg_economy_kmpl,fuel_used_level,odometer_start_km,'
      'odometer_end_km,sample,unconnected';

  static String build({
    required List<RideRecord> oldestFirst,
    required RideZone zone,
  }) {
    final out = StringBuffer()..writeln(header);
    for (final ride in oldestFirst) {
      final s = ride.summary;
      final economy = s.avgEconomy;
      final start = s.odometerStartTenths;
      final end = s.odometerEndTenths;
      out.writeln(
        [
          time(zone: zone, ms: s.start),
          time(zone: zone, ms: s.end),
          s.distanceKm.toStringAsFixed(1),
          if (ride.unconnected) ...[
            '',
            '',
            '',
            '',
          ] else ...[
            (s.durationS / 60).toStringAsFixed(1),
            (s.movingS / 60).toStringAsFixed(1),
            s.avgMovingSpeedKmh.toStringAsFixed(1),
            s.maxSpeedKmh,
          ],
          economy?.toStringAsFixed(1) ?? '',
          s.fuelUsed?.toString() ?? '',
          start == null ? '' : (start / 10).toStringAsFixed(1),
          end == null ? '' : (end / 10).toStringAsFixed(1),
          if (ride.demo) 'yes' else 'no',
          if (ride.unconnected) 'yes' else 'no',
        ].join(','),
      );
    }
    return out.toString();
  }

  static String time({required RideZone zone, required int ms}) {
    final time = zone.at(ms: ms);
    final value = time.toIso8601String().replaceFirst(RegExp(r'Z$'), '');
    if (time.millisecond != 0) {
      return value;
    }
    final seconds = value.substring(0, value.indexOf('.'));
    return time.second == 0
        ? seconds.substring(0, seconds.length - 3)
        : seconds;
  }
}
