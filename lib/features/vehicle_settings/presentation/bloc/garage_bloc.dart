import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_profile.dart';
import '../../domain/usecases/remove_bike_use_case.dart';
import '../../domain/usecases/rename_bike_use_case.dart';
import '../../domain/usecases/select_bike_use_case.dart';
import '../../domain/usecases/update_bike_profile_use_case.dart';
import '../../domain/usecases/watch_garage_use_case.dart';
import '../enums/profile_save_status.dart';
import 'garage_state.dart';

export 'garage_state.dart';

part 'garage_event.dart';

@injectable
class GarageBloc extends Bloc<GarageEvent, GarageState> {
  GarageBloc({
    required WatchGarageUseCase watchGarage,
    required SelectBikeUseCase selectBike,
    required RenameBikeUseCase renameBike,
    required RemoveBikeUseCase removeBike,
    required UpdateBikeProfileUseCase updateBikeProfile,
  }) : _watchGarage = watchGarage,
       _selectBike = selectBike,
       _renameBike = renameBike,
       _removeBike = removeBike,
       _updateBikeProfile = updateBikeProfile,
       super(const GarageState()) {
    on<GarageStarted>(_start, transformer: restartable());
    on<GarageMutation>(_mutate, transformer: sequential());
    on<GarageProfileSaveRequested>(_saveProfile, transformer: sequential());
  }

  final WatchGarageUseCase _watchGarage;
  final SelectBikeUseCase _selectBike;
  final RenameBikeUseCase _renameBike;
  final RemoveBikeUseCase _removeBike;
  final UpdateBikeProfileUseCase _updateBikeProfile;

  Future<void> _start(GarageStarted event, Emitter<GarageState> emit) =>
      emit.onEach(
        _watchGarage(),
        onData: (garage) => emit(state.copyWith(garage: garage, loaded: true)),
        onError: (error, _) => emit(
          state.copyWith(
            loaded: true,
            failure: error is Failure ? error : const Failure.unknown(),
          ),
        ),
      );

  Future<void> _mutate(GarageMutation event, Emitter<GarageState> emit) async {
    if (state.failure != null) {
      emit(state.copyWith(failure: null));
    }
    final result = await switch (event) {
      GarageBikeSelected(:final address) => _selectBike(address: address),
      GarageBikeRenamed(:final address, :final name) => _renameBike(
        address: address,
        name: name,
      ),
      GarageBikeRemoved(:final address) => _removeBike(address: address),
    };
    final failure = result.getLeft().toNullable();
    if (!emit.isDone && failure != null) {
      emit(state.copyWith(failure: failure));
    }
  }

  Future<void> _saveProfile(
    GarageProfileSaveRequested event,
    Emitter<GarageState> emit,
  ) async {
    emit(
      state.copyWith(
        profileSave: ProfileSaveStatus.saving,
        profileFailure: null,
      ),
    );
    final stored = state.bikeAt(address: event.address)?.profile;
    final result = await _updateBikeProfile(
      address: event.address,
      profile: event.profile.copyWith(
        learnedKmpl: stored?.learnedKmpl,
        fuelAnchorOdometerTenths: stored?.fuelAnchorOdometerTenths,
        fuelAnchorLitres: stored?.fuelAnchorLitres,
      ),
    );
    if (emit.isDone) {
      return;
    }
    emit(
      result.fold(
        (failure) => state.copyWith(
          profileSave: ProfileSaveStatus.failed,
          profileFailure: failure,
        ),
        (_) => state.copyWith(profileSave: ProfileSaveStatus.saved),
      ),
    );
  }
}
