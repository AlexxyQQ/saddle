import 'package:freezed_annotation/freezed_annotation.dart';

part 'geo_fix.freezed.dart';

@freezed
abstract class GeoFix with _$GeoFix {
  const factory GeoFix({
    required int t,
    required double latitude,
    required double longitude,
    required double accuracyM,
    double? speedMps,
  }) = _GeoFix;
}
