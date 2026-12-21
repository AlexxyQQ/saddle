import 'package:freezed_annotation/freezed_annotation.dart';

import 'ride_bucket.dart';
import 'ride_record.dart';

part 'period_stats.freezed.dart';

@freezed
abstract class PeriodStats with _$PeriodStats {
  const PeriodStats._();

  const factory PeriodStats({
    required int rides,
    required double totalKm,
    required int durationS,
    required int movingS,
    required double avgSpeedKmh,
    required int topSpeedKmh,
    required List<RideBucket> buckets,
    required List<double> weekdayKm,
    required List<double> hourMinutes,
    required List<double> hourKm,
    required List<double> speedBandMinutes,
    required int activeDays,
    required int longestStreakDays,
    double? previousKm,
    double? avgEconomy,
    int? fuelUsed,
    RideRecord? longestRide,
    RideRecord? fastestRide,
    RideRecord? bestEconomyRide,
  }) = _PeriodStats;

  double? get change {
    final previous = previousKm;
    return previous != null && previous > 0
        ? (totalKm - previous) / previous
        : null;
  }
}
