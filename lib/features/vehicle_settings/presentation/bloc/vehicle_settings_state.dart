import 'package:easy_localization/easy_localization.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/presentation/failure_text.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_display_settings.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_model.dart';
import '../../../../core/services/vehicle/domain/reject_message.dart';
import '../../domain/entities/vehicle_display_info.dart';
import '../../domain/entities/vehicle_settings.dart';
import '../enums/vehicle_model_content.dart';
import '../enums/vehicle_settings_status.dart';

part 'vehicle_settings_state.freezed.dart';

@freezed
abstract class VehicleSettingsState with _$VehicleSettingsState {
  const VehicleSettingsState._();

  const factory VehicleSettingsState({
    @Default(VehicleSettingsStatus.loading) VehicleSettingsStatus status,
    VehicleSettings? settings,
    VehicleDisplayInfo? info,
    @Default(false) bool sending,
    @Default(false) bool sent,
    Failure? failure,
  }) = _VehicleSettingsState;

  String? get errorText => failure?.displayText;

  VehicleModel get resolvedModel => info?.model ?? VehicleModel.fallback;

  bool get connected => info?.connected ?? false;

  bool get canSend => status.isReady && connected && !sending;

  VehicleModel? get picked => settings?.picked;

  String get autoTitle {
    final detected = settings?.detected ?? false;
    final model = settings?.model;
    return detected && model != null
        ? LocaleKeys.features_vehicleSettings_autoDetected.tr(
            args: [model.title],
          )
        : LocaleKeys.features_vehicleSettings_auto.tr();
  }

  String get usingText =>
      LocaleKeys.features_vehicleSettings_using.tr(args: [resolvedModel.title]);

  String get reportedText {
    final code = info?.modelCode;
    if (code == null) {
      return LocaleKeys.features_vehicleSettings_notReported.tr();
    }
    return LocaleKeys.features_vehicleSettings_reported.tr(
      args: [
        '$code',
        code.toRadixString(16).toUpperCase().padLeft(2, '0'),
        '${info?.softwareVersion ?? 0}',
      ],
    );
  }

  int get overspeedKmh =>
      settings?.overspeedKmh ?? VehicleSettings.defaultOverspeedKmh;

  String get overspeedText => LocaleKeys.features_vehicleSettings_overspeedValue
      .tr(args: ['$overspeedKmh']);

  double get overspeedMin => VehicleDisplaySettings.minOverspeedKmh.toDouble();

  double get overspeedMax => VehicleDisplaySettings.maxOverspeedKmh.toDouble();

  int get overspeedDivisions =>
      (VehicleDisplaySettings.maxOverspeedKmh -
          VehicleDisplaySettings.minOverspeedKmh) ~/
      5;

  bool get showWeather => settings?.showWeather ?? true;

  bool get showPlace => settings?.showPlace ?? true;

  String? get weatherHint => resolvedModel.capabilities.weather
      ? null
      : LocaleKeys.features_vehicleSettings_weatherUnsupported.tr();

  String? get placeHint => resolvedModel.capabilities.location
      ? null
      : LocaleKeys.features_vehicleSettings_placeUnsupported.tr();

  bool get showTurns => settings?.showTurns ?? true;

  bool get showCaller => settings?.showCaller ?? true;

  bool get callButtons => settings?.callButtons ?? true;

  bool get rejectSms => settings?.rejectSms ?? false;

  bool get nativeMusic => settings?.nativeMusic ?? false;

  bool get messageCounts => settings?.messageCounts ?? false;

  bool get nativeMusicSupported =>
      resolvedModel.capabilities.musicLayout.supported;

  String get nativeMusicHint => nativeMusicSupported
      ? LocaleKeys.features_vehicleSettings_nativeMusicHint.tr()
      : LocaleKeys.features_vehicleSettings_nativeMusicUnsupported.tr();

  bool get canEditRejectMessage => callButtons && rejectSms;

  String get rejectMessage => settings?.rejectSmsText ?? '';

  int get rejectMessageMax => RejectMessage.max;

  String get rejectMessageHint => LocaleKeys
      .features_vehicleSettings_rejectMessageHint
      .tr(args: [RejectMessage.fallback]);

  String? get sendHint =>
      connected ? null : LocaleKeys.features_vehicleSettings_offline.tr();
}
