import 'package:easy_localization/easy_localization.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/presentation/failure_text.dart';
import '../../domain/entities/cluster_control_info.dart';
import '../enums/cluster_control_action.dart';

part 'cluster_control_state.freezed.dart';

@freezed
abstract class ClusterControlState with _$ClusterControlState {
  const ClusterControlState._();

  const factory ClusterControlState({
    ClusterControlInfo? info,
    @Default(ClusterControlAction.none) ClusterControlAction action,
    @Default(false) bool findSent,
    Failure? failure,
  }) = _ClusterControlState;

  bool get connected => info?.connected ?? false;

  bool get findVisible => info?.findMeSupported ?? false;

  bool get canFind => findVisible && connected && !action.busy;

  bool get finding => action == ClusterControlAction.finding;

  String get findHint =>
      failure?.displayText ??
      (findSent
          ? LocaleKeys.features_clusterControl_findSent.tr()
          : connected
          ? LocaleKeys.features_clusterControl_findHint.tr()
          : LocaleKeys.features_clusterControl_findOffline.tr());

  bool get brightnessVisible => info?.brightnessSupported ?? false;

  bool get cutoffChosen => info?.cutoffChosen ?? false;

  bool get turnSignalCutoff => info?.turnSignalCutoff ?? false;

  bool get canChangeCutoff => brightnessVisible && connected && !action.busy;

  bool get canChangeLevel => canChangeCutoff && cutoffChosen;

  int get level => info?.shownLevel ?? ClusterControlInfo.defaultLevel;

  double get levelMin => ClusterControlInfo.minLevel.toDouble();

  double get levelMax => ClusterControlInfo.maxLevel.toDouble();

  int get levelDivisions => ClusterControlInfo.maxLevel - 1;

  String levelText({required int value}) => LocaleKeys
      .features_clusterControl_level
      .tr(args: ['$value', '${ClusterControlInfo.maxLevel}']);

  String get brightnessHint =>
      failure?.displayText ??
      (!connected
          ? LocaleKeys.features_clusterControl_brightnessOffline.tr()
          : cutoffChosen
          ? LocaleKeys.features_clusterControl_brightnessHint.tr()
          : LocaleKeys.features_clusterControl_chooseCutoff.tr());
}
