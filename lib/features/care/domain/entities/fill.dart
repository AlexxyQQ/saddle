import 'package:freezed_annotation/freezed_annotation.dart';

import '../params/add_fill_params.dart';

part 'fill.freezed.dart';

@freezed
abstract class Fill with _$Fill {
  const Fill._();

  const factory Fill({
    required int id,
    required int t,
    required int odometerTenths,
    required bool full,
    required bool auto,
    String? bike,
    double? litres,
    double? cost,
  }) = _Fill;

  bool get pendingLitres => auto && litres == null;

  Fill edited({required AddFillParams params}) => copyWith(
    odometerTenths: params.odometerTenths,
    litres: params.litres,
    cost: params.cost,
    full: params.full,
  );
}
