import 'dart:math';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/generic/presentation/bloc/paged_list_bloc.dart';
import '../../../../core/services/logger/data/app_logger.dart';
import '../../domain/entities/ride_record.dart';
import '../../domain/params/ride_filter.dart';
import '../../domain/usecases/get_rides_page_use_case.dart';
import '../../domain/usecases/watch_rides_use_case.dart';
import 'ride_history_state.dart';

export 'ride_history_state.dart';

part 'ride_history_event.dart';

@injectable
class RideHistoryBloc extends PagedListBloc<RideRecord, RideFilter> {
  RideHistoryBloc({
    required GetRidesPageUseCase getPage,
    required WatchRidesUseCase watchRides,
    @ignoreParam super.queryDebounce,
  }) : _getPage = getPage,
       _watchRides = watchRides,
       super(
         initialQuery: const RideFilter(),
         fetchPage: (page, filter) => getPage(page: page, filter: filter),
       ) {
    on<RideHistoryWatched>(_watch, transformer: restartable());
    on<RideHistoryRidesChanged>(_reload, transformer: restartable());
  }

  final GetRidesPageUseCase _getPage;
  final WatchRidesUseCase _watchRides;

  @override
  Object? itemId({required RideRecord item}) => item.id;

  Future<void> _watch(
    RideHistoryWatched event,
    Emitter<RideHistoryState> emit,
  ) => emit.onEach(
    _watchRides(),
    onData: (_) => add(const RideHistoryRidesChanged()),
    onError: (Object error, StackTrace stack) => AppLogger.warning(
      'Ride history watch stream failed',
      error: error,
      stackTrace: stack,
    ),
  );

  Future<void> _reload(
    RideHistoryRidesChanged event,
    Emitter<RideHistoryState> emit,
  ) => serialized(() async {
    if (emit.isDone || !state.hasLoaded) {
      return;
    }
    final query = state.query;
    final pages = max(1, (state.items.length / pageSize).ceil());
    final result = await _getPage(
      page: PageRequest.first(limit: pages * pageSize),
      filter: query,
    );
    if (emit.isDone || state.query != query) {
      return;
    }
    emit(
      result.fold(
        (failure) =>
            state.copyWith(status: PagedStatus.idle, failure: () => failure),
        (page) => state.copyWith(
          items: page.items,
          hasMore: page.hasMore,
          nextPage: () => PageRequest(page: pages + 1, limit: pageSize),
          status: PagedStatus.idle,
          failure: () => null,
        ),
      ),
    );
  });
}
