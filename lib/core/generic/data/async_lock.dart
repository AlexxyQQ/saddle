import 'dart:async';

final class AsyncLock {
  Future<void> _tail = Future<void>.value();

  Future<R> synchronized<R>(FutureOr<R> Function() body) {
    final previous = _tail;
    final released = Completer<void>();
    _tail = released.future;
    return previous.then((_) => body()).whenComplete(released.complete);
  }
}
