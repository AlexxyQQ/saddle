import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/error/failure.dart';
import '../../../../../core/presentation/failure_text.dart';
import '../../../../app_settings/domain/usecases/set_has_onboarded_use_case.dart';
import '../../../domain/entities/vehicle.dart';
import '../../../domain/enums/pairing_status.dart';
import '../../../domain/usecases/connect_vehicle_use_case.dart';
import '../../../domain/usecases/disconnect_vehicle_use_case.dart';
import '../../../domain/usecases/scan_for_vehicle_use_case.dart';
import '../../enums/pairing_status_content.dart';

part 'onboarding_pairing_event.dart';
part 'onboarding_pairing_state.dart';

@injectable
class OnboardingPairingBloc
    extends Bloc<OnboardingPairingEvent, OnboardingPairingState> {
  OnboardingPairingBloc({
    required ScanForVehicleUseCase scanForVehicle,
    required ConnectVehicleUseCase connectVehicle,
    required DisconnectVehicleUseCase disconnectVehicle,
    required SetHasOnboardedUseCase setHasOnboarded,
  }) : _scanForVehicle = scanForVehicle,
       _connectVehicle = connectVehicle,
       _disconnectVehicle = disconnectVehicle,
       _setHasOnboarded = setHasOnboarded,
       super(const OnboardingPairingState()) {
    on<PairingScanEvent>(_onScan, transformer: restartable());
    on<PairingConnectRequested>(_onConnect, transformer: droppable());
    on<PairingCompletionEvent>(_onCompleted, transformer: droppable());
  }

  final ScanForVehicleUseCase _scanForVehicle;
  final ConnectVehicleUseCase _connectVehicle;
  final DisconnectVehicleUseCase _disconnectVehicle;
  final SetHasOnboardedUseCase _setHasOnboarded;

  Future<void> _onScan(
    PairingScanEvent event,
    Emitter<OnboardingPairingState> emit,
  ) async {
    if (state.status == PairingStatus.pairing || state.isCompleting) {
      return;
    }
    emit(OnboardingPairingState(isCompleted: state.isCompleted));

    final result = await _scanForVehicle();

    emit(
      result.fold(
        (failure) => state.copyWith(
          status: PairingStatus.failure,
          failure: () => failure,
        ),
        (vehicle) =>
            state.copyWith(status: PairingStatus.ready, vehicle: () => vehicle),
      ),
    );
  }

  Future<void> _onConnect(
    PairingConnectRequested event,
    Emitter<OnboardingPairingState> emit,
  ) async {
    final vehicle = state.vehicle;
    if (state.status != PairingStatus.ready || vehicle == null) {
      return;
    }
    emit(state.copyWith(status: PairingStatus.pairing, failure: () => null));

    final result = await _connectVehicle(vehicle: vehicle);

    emit(
      result.fold(
        (failure) => state.copyWith(
          status: PairingStatus.failure,
          failure: () => failure,
        ),
        (_) => state.copyWith(status: PairingStatus.connected),
      ),
    );
  }

  Future<void> _onCompleted(
    PairingCompletionEvent event,
    Emitter<OnboardingPairingState> emit,
  ) async {
    final allowed = switch (event) {
      PairingFinished() => state.status == PairingStatus.connected,
      PairingSkipped() => state.canSkip,
    };
    if (!allowed || state.isCompleted || state.isCompleting) {
      return;
    }
    emit(state.copyWith(isCompleting: true, failure: () => null));

    final result = await _setHasOnboarded(value: true);

    emit(
      result.fold(
        (failure) =>
            state.copyWith(isCompleting: false, failure: () => failure),
        (_) => state.copyWith(isCompleting: false, isCompleted: true),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _disconnectVehicle();
    return super.close();
  }
}
