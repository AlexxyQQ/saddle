import 'dart:math' as math;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'vehicle.freezed.dart';

@freezed
abstract class Vehicle with _$Vehicle {
  const Vehicle._();

  const factory Vehicle({
    required String id,
    required String name,
    required int rssi,
  }) = _Vehicle;

  static const int measuredPowerAtOneMetre = -59;
  static const double pathLossExponent = 2;

  double get distanceMeters => math
      .pow(10, (measuredPowerAtOneMetre - rssi) / (10 * pathLossExponent))
      .toDouble();
}
