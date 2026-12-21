import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';

EventTransformer<E> debounceRestartable<E>(Duration duration) {
  final switchToLatest = restartable<E>();
  if (duration == Duration.zero) {
    return switchToLatest;
  }
  return (events, mapper) =>
      switchToLatest(events.debounceTime(duration), mapper);
}
