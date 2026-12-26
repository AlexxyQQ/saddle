import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/services/vehicle/domain/enums/display_pin.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_model.dart';

part 'vehicle_settings.freezed.dart';

@freezed
abstract class VehicleSettings with _$VehicleSettings {
  const VehicleSettings._();

  const factory VehicleSettings({
    required String vehicleName,
    VehicleModel? model,
    @Default(false) bool detected,
    @Default('') String riderName,
    @Default('') String lineOne,
    @Default('') String lineTwo,
    @Default(DisplayPin.off) DisplayPin pinnedDisplay,
    int? overspeedKmh,
    @Default(true) bool showWeather,
    @Default(true) bool showPlace,
    @Default(true) bool showTurns,
    @Default(true) bool showCaller,
    @Default(true) bool callButtons,
    @Default(false) bool rejectSms,
    @Default(false) bool nativeMusic,
    @Default(false) bool messageCounts,
    @Default('') String rejectSmsText,
  }) = _VehicleSettings;

  static const int defaultOverspeedKmh = 60;

  VehicleModel? get picked => detected ? null : model;

  bool get overspeedOn => overspeedKmh != null;
}
