import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/ride_period.dart';
import '../enums/ride_sort.dart';

part 'ride_filter.freezed.dart';

@freezed
abstract class RideFilter with _$RideFilter {
  const RideFilter._();

  const factory RideFilter({
    String? bike,
    @Default(RidePeriod.all) RidePeriod period,
    @Default(false) bool starred,
    @Default(false) bool navigated,
    @Default('') String query,
    double? minKm,
    double? maxKm,
    int? minTopSpeedKmh,
    @Default(true) bool samples,
    @Default(RideSort.newest) RideSort sort,
  }) = _RideFilter;

  int get advancedCount => [
    minKm != null || maxKm != null,
    minTopSpeedKmh != null,
    !samples,
    sort != RideSort.newest,
  ].where((changed) => changed).length;
}
