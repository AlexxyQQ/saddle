import 'dart:async';

final class AsyncLock {
  final Object _zoneKey = Object();
  Future<void> _tail = Future<void>.value();

  Future<R> synchronized<R>(FutureOr<R> Function() body) {
    assert(Zone.current[_zoneKey] != true, 'AsyncLock is not reentrant.');
    final previous = _tail;
    final released = Completer<void>();
    _tail = released.future;
    return previous
        .then((_) => runZoned<FutureOr<R>>(body, zoneValues: {_zoneKey: true}))
        .whenComplete(released.complete);
  }
}
