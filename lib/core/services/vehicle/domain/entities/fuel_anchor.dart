import 'package:freezed_annotation/freezed_annotation.dart';

part 'fuel_anchor.freezed.dart';

@freezed
abstract class FuelAnchor with _$FuelAnchor {
  const factory FuelAnchor({
    required int odometerTenths,
    required double litres,
  }) = _FuelAnchor;
}
