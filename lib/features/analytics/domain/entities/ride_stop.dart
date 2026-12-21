import 'package:freezed_annotation/freezed_annotation.dart';

part 'ride_stop.freezed.dart';

@freezed
abstract class RideStop with _$RideStop {
  const RideStop._();

  const factory RideStop({
    required int start,
    required int end,
    required double latitude,
    required double longitude,
  }) = _RideStop;

  int get durationS => (end - start) ~/ 1000;
}
