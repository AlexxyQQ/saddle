import 'package:freezed_annotation/freezed_annotation.dart';

import 'geo_point.dart';

part 'place.freezed.dart';

@freezed
abstract class Place with _$Place {
  const Place._();

  const factory Place({
    required String name,
    required GeoPoint point,
    @Default('') String detail,
  }) = _Place;

  bool get pinned => name.trim().isEmpty;
}
