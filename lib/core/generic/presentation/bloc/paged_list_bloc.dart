import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter/foundation.dart' show protected;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../error/failure.dart';
import '../../../error/typedef.dart';
import '../../data/async_lock.dart';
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

  final AsyncLock _lock = AsyncLock();
  int _generation = 0;
  int _loadId = 0;

  @protected
  Object? onLoadStarted({required PagedListEvent event}) => null;

  @protected
  void onLoadFailed({required Failure failure, Object? token}) {}

  @protected
  Object? itemId({required T item}) => null;

  Future<R> serialized<R>(Future<R> Function() action) =>
      _lock.synchronized(() async {
        _generation++;
        try {
          return await action();
        } finally {
          _generation++;
        }
      });

  Future<void> _onStarted(
    PagedListStarted event,
    Emitter<PagedState<T, Q>> emit,
  ) async {
    if (!state.isInitial) {
      return;
    }
    final token = onLoadStarted(event: event);
    await _loadFirstPage(emit, query: state.query, token: token);
  }

  Future<void> _onRefreshed(
    PagedListRefreshed event,
    Emitter<PagedState<T, Q>> emit,
  ) async {
    final token = onLoadStarted(event: event);
    try {
      await _loadFirstPage(emit, query: state.query, token: token);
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
    final token = onLoadStarted(event: event);
    await _loadFirstPage(emit, query: event.query, token: token);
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
    final loadId = _loadId;
    final token = onLoadStarted(event: event);
    emit(state.copyWith(status: PagedStatus.loadingMore, failure: () => null));

    await _commitLoad(
      emit,
      loadId: loadId,
      request: request,
      query: query,
      token: token,
      onPage: (page) => state.copyWith(
        items: _appendUnique(state.items, page.items),
        hasMore: page.hasMore,
        nextPage: () => request.next(page),
        status: PagedStatus.idle,
      ),
    );
  }

  List<T> _appendUnique(List<T> current, List<T> incoming) {
    final seen = <Object>{};
    for (final item in current) {
      final id = itemId(item: item);
      if (id != null) {
        seen.add(id);
      }
    }
    final fresh = <T>[];
    for (final item in incoming) {
      final id = itemId(item: item);
      if (id == null || seen.add(id)) {
        fresh.add(item);
      }
    }
    return [...current, ...fresh];
  }

  Future<void> _loadFirstPage(
    Emitter<PagedState<T, Q>> emit, {
    required Q query,
    required Object? token,
  }) async {
    final loadId = ++_loadId;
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
    await _commitLoad(
      emit,
      loadId: loadId,
      request: request,
      query: query,
      token: token,
      onPage: (page) => state.copyWith(
        items: page.items,
        hasMore: page.hasMore,
        nextPage: () => request.next(page),
        status: PagedStatus.idle,
        hasLoaded: true,
      ),
    );
  }

  Future<void> _commitLoad(
    Emitter<PagedState<T, Q>> emit, {
    required int loadId,
    required PageRequest request,
    required Q query,
    required Object? token,
    required PagedState<T, Q> Function(PageResult<T> page) onPage,
  }) async {
    var settled = false;
    while (!settled) {
      final generation = _generation;
      final result = await _fetchPage(request, query);
      settled = await _lock.synchronized(() {
        if (emit.isDone || loadId != _loadId) {
          return true;
        }
        if (generation != _generation) {
          return false;
        }
        emit(
          result.fold((failure) {
            onLoadFailed(failure: failure, token: token);
            return state.copyWith(
              status: PagedStatus.idle,
              failure: () => failure,
            );
          }, onPage),
        );
        return true;
      });
    }
  }
}
