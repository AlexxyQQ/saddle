import 'package:freezed_annotation/freezed_annotation.dart';

part 'ride_bucket.freezed.dart';

@freezed
abstract class RideBucket with _$RideBucket {
  const factory RideBucket({
    required DateTime start,
    required bool monthly,
    required double km,
  }) = _RideBucket;
}
