import 'dart:async';

import 'package:equatable/equatable.dart';

abstract class PagedListEvent extends Equatable {
  const PagedListEvent();

  @override
  List<Object?> get props => const [];
}

final class PagedListStarted extends PagedListEvent {
  const PagedListStarted();
}

final class PagedListRefreshed extends PagedListEvent {
  const PagedListRefreshed({this.completion});

  final Completer<void>? completion;
}

final class PagedListNextPageRequested extends PagedListEvent {
  const PagedListNextPageRequested();
}

final class PagedListQueryChanged<Q> extends PagedListEvent {
  const PagedListQueryChanged(this.query);

  final Q query;

  @override
  List<Object?> get props => [query];
}
