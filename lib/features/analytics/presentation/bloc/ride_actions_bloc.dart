import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/typedef.dart';
import '../../../../core/services/vehicle/domain/enums/ride_location_state.dart';
import '../../domain/usecases/add_sample_rides_use_case.dart';
import '../../domain/usecases/delete_sample_rides_use_case.dart';
import '../../domain/usecases/export_rides_use_case.dart';
import '../../domain/usecases/get_record_rides_use_case.dart';
import '../../domain/usecases/set_record_rides_use_case.dart';
import '../../domain/usecases/watch_recording_use_case.dart';
import '../../domain/usecases/watch_rides_use_case.dart';
import '../enums/analytics_notice.dart';
import 'ride_actions_state.dart';

export 'ride_actions_state.dart';

part 'ride_actions_event.dart';

@injectable
class RideActionsBloc extends Bloc<RideActionsEvent, RideActionsState> {
  RideActionsBloc({
    required WatchRidesUseCase watchRides,
    required WatchRecordingUseCase watchRecording,
    required GetRecordRidesUseCase getRecordRides,
    required SetRecordRidesUseCase setRecordRides,
    required ExportRidesUseCase exportRides,
    required AddSampleRidesUseCase addSamples,
    required DeleteSampleRidesUseCase deleteSamples,
  }) : _watchRides = watchRides,
       _watchRecording = watchRecording,
       _getRecordRides = getRecordRides,
       _setRecordRides = setRecordRides,
       _exportRides = exportRides,
       _addSamples = addSamples,
       _deleteSamples = deleteSamples,
       super(const RideActionsState()) {
    on<RideActionsStarted>(_start, transformer: restartable());
    on<RideActionsRecordRidesChanged>(_recordRides, transformer: sequential());
    on<RideActionsExportRequested>(_export, transformer: droppable());
    on<RideActionsSamplesAdded>(
      (event, emit) => _mutate(emit: emit, run: _addSamples()),
      transformer: droppable(),
    );
    on<RideActionsSamplesRemoved>(
      (event, emit) => _mutate(emit: emit, run: _deleteSamples()),
      transformer: droppable(),
    );
  }

  final WatchRidesUseCase _watchRides;
  final WatchRecordingUseCase _watchRecording;
  final GetRecordRidesUseCase _getRecordRides;
  final SetRecordRidesUseCase _setRecordRides;
  final ExportRidesUseCase _exportRides;
  final AddSampleRidesUseCase _addSamples;
  final DeleteSampleRidesUseCase _deleteSamples;

  Future<void> _start(
    RideActionsStarted event,
    Emitter<RideActionsState> emit,
  ) async {
    final record = await _getRecordRides();
    if (emit.isDone) {
      return;
    }
    emit(
      record.fold(
        (failure) => state.copyWith(failure: failure),
        (enabled) => state.copyWith(recordRides: enabled),
      ),
    );
    await Future.wait([
      emit.onEach(
        _watchRides(),
        onData: (rides) =>
            emit(state.copyWith(hasSamples: rides.any((ride) => ride.demo))),
        onError: (error, _) => emit(
          state.copyWith(
            failure: error is Failure ? error : const Failure.unknown(),
          ),
        ),
      ),
      emit.onEach(
        _watchRecording(),
        onData: (recording) => emit(
          state.copyWith(
            recording: recording,
            recordingDistanceM: recording ? state.recordingDistanceM : 0,
          ),
        ),
        onError: (error, _) => emit(
          state.copyWith(
            recording: false,
            failure: error is Failure ? error : const Failure.unknown(),
          ),
        ),
      ),
      emit.onEach(
        _watchRecording.watchLocation(),
        onData: (location) => emit(state.copyWith(location: location)),
        onError: (_, _) =>
            emit(state.copyWith(location: RideLocationState.lost)),
      ),
      emit.onEach(
        _watchRecording.watchTrack(),
        onData: (track) =>
            emit(state.copyWith(recordingDistanceM: track.distanceM)),
        onError: (error, _) => emit(
          state.copyWith(
            failure: error is Failure ? error : const Failure.unknown(),
          ),
        ),
      ),
    ]);
  }

  Future<void> _recordRides(
    RideActionsRecordRidesChanged event,
    Emitter<RideActionsState> emit,
  ) async {
    final previous = state.recordRides;
    emit(state.copyWith(recordRides: event.enabled, failure: null));
    final result = await _setRecordRides(enabled: event.enabled);
    final failure = result.getLeft().toNullable();
    if (!emit.isDone && failure != null) {
      emit(state.copyWith(recordRides: previous, failure: failure));
    }
  }

  Future<void> _export(
    RideActionsExportRequested event,
    Emitter<RideActionsState> emit,
  ) async {
    emit(state.copyWith(exporting: true, notice: null, failure: null));
    final result = await _exportRides();
    if (emit.isDone) {
      return;
    }
    emit(
      result.fold(
        (failure) => state.copyWith(exporting: false, failure: failure),
        (exported) => state.copyWith(
          exporting: false,
          notice: exported ? null : AnalyticsNotice.exportEmpty,
        ),
      ),
    );
  }

  Future<void> _mutate({
    required Emitter<RideActionsState> emit,
    required ResultFuture<void> run,
  }) async {
    emit(state.copyWith(failure: null));
    final result = await run;
    final failure = result.getLeft().toNullable();
    if (!emit.isDone && failure != null) {
      emit(state.copyWith(failure: failure));
    }
  }
}
