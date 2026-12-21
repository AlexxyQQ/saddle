import 'package:equatable/equatable.dart';

import '../../../error/failure.dart';
import '../../../presentation/failure_text.dart';
import '../../domain/entities/page.dart';
import '../enums/paged_status.dart';

export '../enums/paged_status.dart';

final class PagedState<T, Q> extends Equatable {
  const PagedState({
    required this.query,
    this.items = const [],
    this.status = PagedStatus.initial,
    this.hasMore = true,
    this.nextPage,
    this.failure,
    this.hasLoaded = false,
  });

  final List<T> items;
  final Q query;
  final PagedStatus status;

  final bool hasMore;

  final PageRequest? nextPage;

  final Failure? failure;

  final bool hasLoaded;

  bool get isInitial => status == PagedStatus.initial;
  bool get isLoadingFirst => status == PagedStatus.loadingFirst;
  bool get isRefreshing => status == PagedStatus.refreshing;
  bool get isLoadingMore => status == PagedStatus.loadingMore;
  bool get isBusy => status.isBusy;
  bool get showInitialLoader => items.isEmpty && (isInitial || isBusy);
  bool get showBlockingError => items.isEmpty && failure != null;
  bool get showFailureBanner => items.isNotEmpty && failure != null;
  String? get failureMessage => failure?.displayText;

  bool get isEmpty => hasLoaded && items.isEmpty;

  bool get canLoadMore =>
      status == PagedStatus.idle && hasMore && nextPage != null;

  PagedState<T, Q> copyWith({
    List<T>? items,
    Q? query,
    PagedStatus? status,
    bool? hasMore,
    PageRequest? Function()? nextPage,
    Failure? Function()? failure,
    bool? hasLoaded,
  }) {
    return PagedState<T, Q>(
      items: items ?? this.items,
      query: query ?? this.query,
      status: status ?? this.status,
      hasMore: hasMore ?? this.hasMore,
      nextPage: nextPage != null ? nextPage() : this.nextPage,
      failure: failure != null ? failure() : this.failure,
      hasLoaded: hasLoaded ?? this.hasLoaded,
    );
  }

  @override
  List<Object?> get props => [
    items,
    query,
    status,
    hasMore,
    nextPage,
    failure,
    hasLoaded,
  ];
}
