import 'package:freezed_annotation/freezed_annotation.dart';

part 'add_fill_params.freezed.dart';

@freezed
abstract class AddFillParams with _$AddFillParams {
  const factory AddFillParams({
    required int odometerTenths,
    required bool full,
    double? litres,
    double? cost,
    @Default(false) bool auto,
  }) = _AddFillParams;
}
