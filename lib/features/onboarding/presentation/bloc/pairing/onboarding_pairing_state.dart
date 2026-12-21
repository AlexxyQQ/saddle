part of 'onboarding_pairing_bloc.dart';

final class OnboardingPairingState extends Equatable {
  const OnboardingPairingState({
    this.status = PairingStatus.scanning,
    this.vehicle,
    this.failure,
    this.isCompleting = false,
    this.isCompleted = false,
  });

  final PairingStatus status;
  final Vehicle? vehicle;
  final Failure? failure;
  final bool isCompleting;
  final bool isCompleted;

  bool get isBusy =>
      status == PairingStatus.scanning ||
      status == PairingStatus.pairing ||
      isCompleting ||
      isCompleted;

  bool get canRetry => status == PairingStatus.failure || failure != null;

  bool get canGoBack =>
      status != PairingStatus.pairing && !isCompleting && !isCompleted;

  bool get canSkip =>
      status != PairingStatus.pairing &&
      status != PairingStatus.connected &&
      !isCompleting &&
      !isCompleted;

  bool get showsBlip => vehicle != null && status != PairingStatus.failure;

  String get distanceLabel => vehicle?.distanceMeters.toStringAsFixed(1) ?? '';

  String? get radarSemanticLabel => status == PairingStatus.scanning
      ? LocaleKeys.features_onboarding_pairing_radarLabel.tr()
      : null;

  String get blipLabel => status == PairingStatus.connected
      ? LocaleKeys.features_onboarding_pairing_blip_locked.tr()
      : LocaleKeys.features_onboarding_pairing_blip_label.tr(
          namedArgs: {'distance': distanceLabel},
        );

  String get blipSemanticLabel => switch (status) {
    PairingStatus.connected =>
      LocaleKeys.features_onboarding_pairing_blip_semanticConnected.tr(),
    PairingStatus.ready =>
      LocaleKeys.features_onboarding_pairing_blip_semanticReady.tr(
        namedArgs: {'distance': distanceLabel},
      ),
    PairingStatus.scanning ||
    PairingStatus.pairing ||
    PairingStatus.failure => vehicle?.name ?? '',
  };

  String get pairingDetailsMessage {
    final failure = this.failure;
    if (failure != null) {
      return failure.displayText;
    }
    if (isCompleting) {
      return LocaleKeys.features_onboarding_pairing_status_completing.tr();
    }
    return status.message(distance: distanceLabel);
  }

  String get ctaLabel {
    if (failure != null) {
      return LocaleKeys.features_onboarding_pairing_cta_retry.tr();
    }
    if (isCompleting) {
      return LocaleKeys.features_onboarding_pairing_cta_completing.tr();
    }
    return status.ctaLabel;
  }

  String get ctaIdentifier =>
      canRetry ? 'onboarding_pairing_retry' : 'onboarding_pairing_cta';

  OnboardingPairingEvent? get primaryEvent {
    if (isBusy) {
      return null;
    }
    return switch (status) {
      PairingStatus.ready => const PairingConnectRequested(),
      PairingStatus.connected => const PairingFinished(),
      PairingStatus.failure => const PairingRetried(),
      PairingStatus.scanning || PairingStatus.pairing => null,
    };
  }

  OnboardingPairingState copyWith({
    PairingStatus? status,
    Vehicle? Function()? vehicle,
    Failure? Function()? failure,
    bool? isCompleting,
    bool? isCompleted,
  }) {
    return OnboardingPairingState(
      status: status ?? this.status,
      vehicle: vehicle != null ? vehicle() : this.vehicle,
      failure: failure != null ? failure() : this.failure,
      isCompleting: isCompleting ?? this.isCompleting,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  @override
  List<Object?> get props => [
    status,
    vehicle,
    failure,
    isCompleting,
    isCompleted,
  ];
}
