import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failure.dart';
import '../../domain/enums/ride_period.dart';
import '../../domain/usecases/watch_rides_use_case.dart';
import '../enums/analytics_view_status.dart';
import 'analytics_state.dart';

export 'analytics_state.dart';

part 'analytics_event.dart';

@injectable
class AnalyticsBloc extends Bloc<AnalyticsEvent, AnalyticsState> {
  AnalyticsBloc({
    required WatchRidesUseCase watchRides,
    @ignoreParam DateTime Function() now = DateTime.now,
  }) : _watchRides = watchRides,
       super(AnalyticsState(now: now)) {
    on<AnalyticsStarted>(_start, transformer: restartable());
    on<AnalyticsPeriodChanged>(
      (event, emit) => emit(state.copyWith(period: event.period)),
    );
  }

  final WatchRidesUseCase _watchRides;

  Future<void> _start(
    AnalyticsStarted event,
    Emitter<AnalyticsState> emit,
  ) async {
    emit(state.copyWith(status: AnalyticsViewStatus.loading, failure: null));
    await emit.onEach(
      _watchRides(),
      onData: (rides) => emit(
        state.copyWith(
          status: AnalyticsViewStatus.ready,
          rides: rides,
          failure: null,
        ),
      ),
      onError: (error, _) => emit(
        state.copyWith(
          status: state.status.isReady
              ? AnalyticsViewStatus.ready
              : AnalyticsViewStatus.failure,
          failure: error is Failure ? error : const Failure.unknown(),
        ),
      ),
    );
  }
}
