import 'package:equatable/equatable.dart';

final class PageRequest extends Equatable {
  const PageRequest({required this.limit, this.page = firstPage, this.cursor})
    : assert(page >= firstPage, 'page is 1-based'),
      assert(limit > 0, 'limit must be positive');

  const PageRequest.first({required int limit}) : this(limit: limit);

  static const int firstPage = 1;

  final int page;
  final int limit;
  final String? cursor;

  bool get isFirst => page == firstPage;

  int get offset => (page - firstPage) * limit;

  PageRequest next(PageResult<Object?> result) =>
      PageRequest(page: page + 1, limit: limit, cursor: result.nextCursor);

  @override
  List<Object?> get props => [page, limit, cursor];

  @override
  String toString() =>
      'PageRequest(page: $page, limit: $limit, cursor: $cursor)';
}

final class PageResult<T> extends Equatable {
  const PageResult({
    required this.items,
    required this.hasMore,
    this.nextCursor,
  });

  factory PageResult.fromItems(List<T> items, {required PageRequest request}) =>
      PageResult(items: items, hasMore: items.length >= request.limit);

  final List<T> items;

  final bool hasMore;

  final String? nextCursor;

  PageResult<R> map<R>(R Function(T item) convert) => PageResult<R>(
    items: items.map(convert).toList(growable: false),
    hasMore: hasMore,
    nextCursor: nextCursor,
  );

  @override
  List<Object?> get props => [items, hasMore, nextCursor];
}
