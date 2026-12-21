import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/typedef.dart';
import '../../domain/usecases/dismiss_missed_ride_use_case.dart';
import '../../domain/usecases/mark_missed_ride_prompted_use_case.dart';
import '../../domain/usecases/record_missed_ride_use_case.dart';
import '../../domain/usecases/watch_missed_rides_use_case.dart';
import 'missed_ride_state.dart';

export 'missed_ride_state.dart';

part 'missed_ride_event.dart';

@injectable
class MissedRideBloc extends Bloc<MissedRideEvent, MissedRideState> {
  MissedRideBloc({
    required WatchMissedRidesUseCase watch,
    required MarkMissedRidePromptedUseCase markPrompted,
    required RecordMissedRideUseCase record,
    required DismissMissedRideUseCase dismiss,
  }) : _watch = watch,
       _markPrompted = markPrompted,
       _record = record,
       _dismiss = dismiss,
       super(const MissedRideState()) {
    on<MissedRideStarted>(_start, transformer: restartable());
    on<MissedRidePrompted>(_prompted, transformer: sequential());
    on<MissedRideSaved>(
      (event, emit) => _answer(
        emit: emit,
        run: () => _record(id: event.id),
      ),
      transformer: droppable(),
    );
    on<MissedRideDiscarded>(
      (event, emit) => _answer(
        emit: emit,
        run: () => _dismiss(id: event.id),
      ),
      transformer: droppable(),
    );
  }

  final WatchMissedRidesUseCase _watch;
  final MarkMissedRidePromptedUseCase _markPrompted;
  final RecordMissedRideUseCase _record;
  final DismissMissedRideUseCase _dismiss;

  Future<void> _start(
    MissedRideStarted event,
    Emitter<MissedRideState> emit,
  ) async {
    if (state.failure != null) {
      emit(state.copyWith(failure: null));
    }
    await emit.forEach(
      _watch(),
      onData: (rides) => state.copyWith(
        rides: rides,
        failure: rides.firstOrNull?.id == state.current?.id
            ? state.failure
            : null,
      ),
      onError: (error, _) => state.copyWith(
        failure: error is Failure ? error : const Failure.unknown(),
      ),
    );
  }

  Future<void> _prompted(
    MissedRidePrompted event,
    Emitter<MissedRideState> emit,
  ) async {
    emit(state.copyWith(shown: {...state.shown, event.id}));
    final result = await _markPrompted(id: event.id);
    final failure = result.getLeft().toNullable();
    if (!emit.isDone && failure != null) {
      emit(state.copyWith(failure: failure));
    }
  }

  Future<void> _answer({
    required Emitter<MissedRideState> emit,
    required ResultFuture<void> Function() run,
  }) async {
    if (state.busy) {
      return;
    }
    emit(state.copyWith(busy: true, failure: null));
    final result = await run();
    if (!emit.isDone) {
      emit(state.copyWith(busy: false, failure: result.getLeft().toNullable()));
    }
  }
}
