import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../domain/enums/pairing_status.dart';

extension PairingStatusContent on PairingStatus {
  String get title {
    final (line1, line2) = switch (this) {
      PairingStatus.scanning => (
        LocaleKeys.features_onboarding_pairing_title_scanning_line1,
        LocaleKeys.features_onboarding_pairing_title_scanning_line2,
      ),
      PairingStatus.ready => (
        LocaleKeys.features_onboarding_pairing_title_ready_line1,
        LocaleKeys.features_onboarding_pairing_title_ready_line2,
      ),
      PairingStatus.pairing => (
        LocaleKeys.features_onboarding_pairing_title_pairing_line1,
        LocaleKeys.features_onboarding_pairing_title_pairing_line2,
      ),
      PairingStatus.connected => (
        LocaleKeys.features_onboarding_pairing_title_connected_line1,
        LocaleKeys.features_onboarding_pairing_title_connected_line2,
      ),
      PairingStatus.failure => (
        LocaleKeys.features_onboarding_pairing_title_failure_line1,
        LocaleKeys.features_onboarding_pairing_title_failure_line2,
      ),
    };
    return '${line1.tr()}\n${line2.tr()}';
  }

  String message({required String distance}) => switch (this) {
    PairingStatus.scanning =>
      LocaleKeys.features_onboarding_pairing_status_scanning.tr(),
    PairingStatus.ready =>
      LocaleKeys.features_onboarding_pairing_status_ready.tr(
        namedArgs: {'distance': distance},
      ),
    PairingStatus.pairing =>
      LocaleKeys.features_onboarding_pairing_status_pairing.tr(),
    PairingStatus.connected =>
      LocaleKeys.features_onboarding_pairing_status_connected.tr(),
    PairingStatus.failure =>
      LocaleKeys.features_onboarding_pairing_status_failure.tr(),
  };

  String meta({required int rssi}) => switch (this) {
    PairingStatus.scanning =>
      LocaleKeys.features_onboarding_pairing_meta_scanning.tr(),
    PairingStatus.ready => LocaleKeys.features_onboarding_pairing_meta_ready.tr(
      namedArgs: {'rssi': '$rssi'},
    ),
    PairingStatus.pairing =>
      LocaleKeys.features_onboarding_pairing_meta_pairing.tr(),
    PairingStatus.connected =>
      LocaleKeys.features_onboarding_pairing_meta_connected.tr(),
    PairingStatus.failure =>
      LocaleKeys.features_onboarding_pairing_meta_failure.tr(),
  };

  String get ctaLabel => switch (this) {
    PairingStatus.scanning =>
      LocaleKeys.features_onboarding_pairing_cta_scanning.tr(),
    PairingStatus.ready =>
      LocaleKeys.features_onboarding_pairing_cta_connect.tr(),
    PairingStatus.pairing =>
      LocaleKeys.features_onboarding_pairing_cta_pairing.tr(),
    PairingStatus.connected =>
      LocaleKeys.features_onboarding_pairing_cta_openCockpit.tr(),
    PairingStatus.failure =>
      LocaleKeys.features_onboarding_pairing_cta_retry.tr(),
  };

  IconData get ctaIcon => switch (this) {
    PairingStatus.connected => Icons.arrow_forward,
    PairingStatus.failure => Icons.refresh,
    PairingStatus.scanning ||
    PairingStatus.ready ||
    PairingStatus.pairing => Icons.radar,
  };

  IconData get radarIcon => this == PairingStatus.connected
      ? Icons.bluetooth_connected
      : Icons.bluetooth_searching;

  Duration get sweepPeriod => this == PairingStatus.pairing
      ? const Duration(milliseconds: 1500)
      : const Duration(milliseconds: 3200);
}
