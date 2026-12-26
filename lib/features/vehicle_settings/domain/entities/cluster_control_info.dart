import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/services/vehicle/domain/enums/vehicle_model.dart';

part 'cluster_control_info.freezed.dart';

@freezed
abstract class ClusterControlInfo with _$ClusterControlInfo {
  const ClusterControlInfo._();

  const factory ClusterControlInfo({
    required VehicleModel model,
    @Default(false) bool connected,
    int? level,
    bool? turnSignalCutoff,
  }) = _ClusterControlInfo;

  static const int minLevel = 1;
  static const int maxLevel = 5;
  static const int defaultLevel = 5;

  bool get findMeSupported => model.capabilities.findMe;

  bool get brightnessSupported => model.capabilities.brightness;

  bool get cutoffChosen => turnSignalCutoff != null;

  int get shownLevel => (level ?? defaultLevel).clamp(minLevel, maxLevel);
}
