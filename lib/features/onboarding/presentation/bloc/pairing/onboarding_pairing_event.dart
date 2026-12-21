part of 'onboarding_pairing_bloc.dart';

sealed class OnboardingPairingEvent extends Equatable {
  const OnboardingPairingEvent();

  @override
  List<Object?> get props => const [];
}

sealed class PairingScanEvent extends OnboardingPairingEvent {
  const PairingScanEvent();
}

final class PairingStarted extends PairingScanEvent {
  const PairingStarted();
}

final class PairingRetried extends PairingScanEvent {
  const PairingRetried();
}

final class PairingConnectRequested extends OnboardingPairingEvent {
  const PairingConnectRequested();
}

sealed class PairingCompletionEvent extends OnboardingPairingEvent {
  const PairingCompletionEvent();
}

final class PairingFinished extends PairingCompletionEvent {
  const PairingFinished();
}

final class PairingSkipped extends PairingCompletionEvent {
  const PairingSkipped();
}
