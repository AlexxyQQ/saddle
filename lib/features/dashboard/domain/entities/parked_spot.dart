import 'package:freezed_annotation/freezed_annotation.dart';

part 'parked_spot.freezed.dart';

@freezed
abstract class ParkedSpot with _$ParkedSpot {
  const factory ParkedSpot({
    required double latitude,
    required double longitude,
    required DateTime parkedAt,
    String? place,
  }) = _ParkedSpot;
}
