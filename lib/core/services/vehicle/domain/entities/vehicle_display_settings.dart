import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/display_pin.dart';
import '../reject_message.dart';

part 'vehicle_display_settings.freezed.dart';

@freezed
abstract class VehicleDisplaySettings with _$VehicleDisplaySettings {
  const VehicleDisplaySettings._();

  const factory VehicleDisplaySettings({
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
  }) = _VehicleDisplaySettings;

  static const int minOverspeedKmh = 30;
  static const int maxOverspeedKmh = 120;

  String get rejectMessage => RejectMessage.text(custom: rejectSmsText);
}
