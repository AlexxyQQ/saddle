import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter/foundation.dart' show protected;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../error/failure.dart';
import '../../../error/typedef.dart';
import '../../domain/entities/page.dart';
import 'event_transformers.dart';
import 'paged_list_event.dart';
import 'paged_state.dart';

export '../../domain/entities/page.dart';
export 'paged_list_event.dart';
export 'paged_state.dart';

typedef PageFetcher<T, Q> =
    ResultFuture<PageResult<T>> Function(PageRequest request, Q query);

class PagedListBloc<T, Q> extends Bloc<PagedListEvent, PagedState<T, Q>> {
  PagedListBloc({
    required PageFetcher<T, Q> fetchPage,
    required Q initialQuery,
    this.pageSize = 20,
    Duration queryDebounce = const Duration(milliseconds: 350),
  }) : _fetchPage = fetchPage,
       super(PagedState<T, Q>(query: initialQuery)) {
    on<PagedListStarted>(_onStarted, transformer: droppable());
    on<PagedListRefreshed>(_onRefreshed, transformer: restartable());
    on<PagedListQueryChanged<Q>>(
      _onQueryChanged,
      transformer: debounceRestartable(queryDebounce),
    );
    on<PagedListNextPageRequested>(
      _onNextPageRequested,
      transformer: droppable(),
    );
  }

  final int pageSize;

  final PageFetcher<T, Q> _fetchPage;

  @protected
  void onLoadStarted({required PagedListEvent event}) {}

  @protected
  void onLoadFailed({required Failure failure}) {}

  Future<void> _onStarted(
    PagedListStarted event,
    Emitter<PagedState<T, Q>> emit,
  ) async {
    if (!state.isInitial) {
      return;
    }
    onLoadStarted(event: event);
    await _loadFirstPage(emit, query: state.query);
  }

  Future<void> _onRefreshed(
    PagedListRefreshed event,
    Emitter<PagedState<T, Q>> emit,
  ) async {
    onLoadStarted(event: event);
    try {
      await _loadFirstPage(emit, query: state.query);
    } finally {
      final completion = event.completion;
      if (completion != null && !completion.isCompleted) {
        completion.complete();
      }
    }
  }

  Future<void> _onQueryChanged(
    PagedListQueryChanged<Q> event,
    Emitter<PagedState<T, Q>> emit,
  ) async {
    if (event.query == state.query && state.hasLoaded) {
      return;
    }
    onLoadStarted(event: event);
    await _loadFirstPage(emit, query: event.query);
  }

  Future<void> _onNextPageRequested(
    PagedListNextPageRequested event,
    Emitter<PagedState<T, Q>> emit,
  ) async {
    final request = state.nextPage;
    if (!state.canLoadMore || request == null) {
      return;
    }
    final query = state.query;
    onLoadStarted(event: event);
    emit(state.copyWith(status: PagedStatus.loadingMore, failure: () => null));

    final result = await _fetchPage(request, query);

    if (emit.isDone ||
        state.status != PagedStatus.loadingMore ||
        state.query != query) {
      return;
    }
    emit(
      result.fold(
        (failure) {
          onLoadFailed(failure: failure);
          return state.copyWith(
            status: PagedStatus.idle,
            failure: () => failure,
          );
        },
        (page) => state.copyWith(
          items: [...state.items, ...page.items],
          hasMore: page.hasMore,
          nextPage: () => request.next(page),
          status: PagedStatus.idle,
        ),
      ),
    );
  }

  Future<void> _loadFirstPage(
    Emitter<PagedState<T, Q>> emit, {
    required Q query,
  }) async {
    final queryChanged = query != state.query;
    emit(
      queryChanged
          ? state.copyWith(
              query: query,
              items: const [],
              hasMore: false,
              nextPage: () => null,
              hasLoaded: false,
              status: PagedStatus.loadingFirst,
              failure: () => null,
            )
          : state.copyWith(
              status: state.items.isEmpty
                  ? PagedStatus.loadingFirst
                  : PagedStatus.refreshing,
              failure: () => null,
            ),
    );

    final request = PageRequest.first(limit: pageSize);
    final result = await _fetchPage(request, query);

    if (emit.isDone || state.query != query) {
      return;
    }
    emit(
      result.fold(
        (failure) {
          onLoadFailed(failure: failure);
          return state.copyWith(
            status: PagedStatus.idle,
            failure: () => failure,
          );
        },
        (page) => state.copyWith(
          items: page.items,
          hasMore: page.hasMore,
          nextPage: () => request.next(page),
          status: PagedStatus.idle,
          hasLoaded: true,
        ),
      ),
    );
  }
}
