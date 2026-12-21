import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/services/vehicle/domain/enums/vehicle_model.dart';

part 'vehicle_display_info.freezed.dart';

@freezed
abstract class VehicleDisplayInfo with _$VehicleDisplayInfo {
  const factory VehicleDisplayInfo({
    required VehicleModel model,
    @Default(false) bool connected,
    int? modelCode,
    int? softwareVersion,
  }) = _VehicleDisplayInfo;
}
