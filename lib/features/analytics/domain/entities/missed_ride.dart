import 'package:freezed_annotation/freezed_annotation.dart';

part 'missed_ride.freezed.dart';

@freezed
abstract class MissedRide with _$MissedRide {
  const MissedRide._();

  const factory MissedRide({
    required int id,
    required String bike,
    required int fromOdometerTenths,
    required int toOdometerTenths,
    required int fromT,
    required int toT,
    @Default(false) bool prompted,
  }) = _MissedRide;

  int get distanceM => (toOdometerTenths - fromOdometerTenths) * 100;

  double get distanceKm => distanceM / 1000;
}
