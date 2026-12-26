import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failure.dart';
import '../../domain/usecases/reset_status_session_use_case.dart';
import '../../domain/usecases/watch_vehicle_status_use_case.dart';
import '../enums/vehicle_status_load.dart';
import 'vehicle_status_state.dart';

export 'vehicle_status_state.dart';

part 'vehicle_status_event.dart';

@injectable
class VehicleStatusBloc extends Bloc<VehicleStatusEvent, VehicleStatusState> {
  VehicleStatusBloc({
    required WatchVehicleStatusUseCase watchStatus,
    required ResetStatusSessionUseCase resetSession,
  }) : _watchStatus = watchStatus,
       _resetSession = resetSession,
       super(const VehicleStatusState()) {
    on<VehicleStatusStarted>(_start, transformer: restartable());
    on<VehicleStatusSessionReset>(_reset, transformer: droppable());
  }

  final WatchVehicleStatusUseCase _watchStatus;
  final ResetStatusSessionUseCase _resetSession;

  Future<void> _start(
    VehicleStatusStarted event,
    Emitter<VehicleStatusState> emit,
  ) async {
    emit(const VehicleStatusState());
    await emit.onEach(
      _watchStatus(),
      onData: (status) => emit(
        state.copyWith(
          load: VehicleStatusLoad.ready,
          status: status,
          failure: null,
        ),
      ),
      onError: (error, _) => emit(
        state.copyWith(
          load: state.load.isReady
              ? VehicleStatusLoad.ready
              : VehicleStatusLoad.failure,
          failure: error is Failure ? error : const Failure.unknown(),
        ),
      ),
    );
  }

  Future<void> _reset(
    VehicleStatusSessionReset event,
    Emitter<VehicleStatusState> emit,
  ) async {
    final result = await _resetSession();
    if (emit.isDone) {
      return;
    }
    result.fold(
      (failure) => emit(state.copyWith(failure: failure)),
      (_) => emit(state.copyWith(failure: null)),
    );
  }
}
