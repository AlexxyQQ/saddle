import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/presentation/design/tokens/tokens.dart';
import '../../domain/enums/status_view.dart';

extension StatusViewContent on StatusView {
  String get title => switch (this) {
    StatusView.live => LocaleKeys.features_vehicleStatus_view_live_title.tr(),
    StatusView.lastKnown =>
      LocaleKeys.features_vehicleStatus_view_lastKnown_title.tr(),
    StatusView.waiting =>
      LocaleKeys.features_vehicleStatus_view_waiting_title.tr(),
    StatusView.unavailable =>
      LocaleKeys.features_vehicleStatus_view_unavailable_title.tr(),
    StatusView.unsupported =>
      LocaleKeys.features_vehicleStatus_view_unsupported_title.tr(),
  };

  String? get message => switch (this) {
    StatusView.live => null,
    StatusView.lastKnown =>
      LocaleKeys.features_vehicleStatus_view_lastKnown_message.tr(),
    StatusView.waiting =>
      LocaleKeys.features_vehicleStatus_view_waiting_message.tr(),
    StatusView.unavailable =>
      LocaleKeys.features_vehicleStatus_view_unavailable_message.tr(),
    StatusView.unsupported =>
      LocaleKeys.features_vehicleStatus_view_unsupported_message.tr(),
  };

  IconData get icon => switch (this) {
    StatusView.live => Icons.sensors_rounded,
    StatusView.lastKnown => Icons.history_rounded,
    StatusView.waiting => Icons.hourglass_empty_rounded,
    StatusView.unavailable => Icons.bluetooth_disabled_rounded,
    StatusView.unsupported => Icons.block_rounded,
  };

  SaddleTone get tone => switch (this) {
    StatusView.live => SaddleTone.success,
    StatusView.lastKnown => SaddleTone.warning,
    StatusView.waiting => SaddleTone.neutral,
    StatusView.unavailable => SaddleTone.neutral,
    StatusView.unsupported => SaddleTone.neutral,
  };

  String get cardSummary => switch (this) {
    StatusView.live => LocaleKeys.features_vehicleStatus_cardLive.tr(),
    StatusView.lastKnown =>
      LocaleKeys.features_vehicleStatus_cardLastKnown.tr(),
    StatusView.waiting => LocaleKeys.features_vehicleStatus_cardWaiting.tr(),
    StatusView.unavailable =>
      LocaleKeys.features_vehicleStatus_cardOffline.tr(),
    StatusView.unsupported =>
      LocaleKeys.features_vehicleStatus_view_unsupported_title.tr(),
  };
}
