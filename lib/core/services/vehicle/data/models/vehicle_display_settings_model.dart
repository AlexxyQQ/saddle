import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/vehicle_display_settings.dart';
import '../../domain/enums/display_pin.dart';

part 'vehicle_display_settings_model.freezed.dart';
part 'vehicle_display_settings_model.g.dart';

@freezed
abstract class VehicleDisplaySettingsModel with _$VehicleDisplaySettingsModel {
  const VehicleDisplaySettingsModel._();

  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory VehicleDisplaySettingsModel({
    @Default('') String riderName,
    @Default('') String lineOne,
    @Default('') String lineTwo,
    @Default(false) bool continuousRange,
    // ignore: invalid_annotation_target
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    DisplayPin? pinnedDisplay,
    int? overspeedKmh,
    @Default(true) bool showWeather,
    @Default(true) bool showPlace,
    @Default(true) bool showTurns,
    @Default(true) bool showCaller,
    @Default(true) bool callButtons,
    @Default(false) bool rejectSms,
    @Default('') String rejectSmsText,
    @Default(false) bool nativeMusic,
    @Default(false) bool messageCounts,
  }) = _VehicleDisplaySettingsModel;

  factory VehicleDisplaySettingsModel.fromJson(Map<String, dynamic> json) =>
      _$VehicleDisplaySettingsModelFromJson(json);

  factory VehicleDisplaySettingsModel.fromEntity({
    required VehicleDisplaySettings settings,
  }) => VehicleDisplaySettingsModel(
    riderName: settings.riderName,
    lineOne: settings.lineOne,
    lineTwo: settings.lineTwo,
    pinnedDisplay: settings.pinnedDisplay,
    overspeedKmh: settings.overspeedKmh,
    showWeather: settings.showWeather,
    showPlace: settings.showPlace,
    showTurns: settings.showTurns,
    showCaller: settings.showCaller,
    callButtons: settings.callButtons,
    rejectSms: settings.rejectSms,
    rejectSmsText: settings.rejectSmsText,
    nativeMusic: settings.nativeMusic,
    messageCounts: settings.messageCounts,
  );

  VehicleDisplaySettings toEntity() => VehicleDisplaySettings(
    riderName: riderName,
    lineOne: lineOne,
    lineTwo: lineTwo,
    pinnedDisplay:
        pinnedDisplay ?? (continuousRange ? DisplayPin.range : DisplayPin.off),
    overspeedKmh: overspeedKmh,
    showWeather: showWeather,
    showPlace: showPlace,
    showTurns: showTurns,
    showCaller: showCaller,
    callButtons: callButtons,
    rejectSms: rejectSms,
    rejectSmsText: rejectSmsText,
    nativeMusic: nativeMusic,
    messageCounts: messageCounts,
  );
}
