import 'package:freezed_annotation/freezed_annotation.dart';

part 'fuel_span.freezed.dart';

@freezed
abstract class FuelSpan with _$FuelSpan {
  const FuelSpan._();

  const factory FuelSpan({
    required int fromTenths,
    required int toTenths,
    required double litres,
    double? cost,
  }) = _FuelSpan;

  double get km => (toTenths - fromTenths) / 10;

  double get kmpl => km / litres;
}
