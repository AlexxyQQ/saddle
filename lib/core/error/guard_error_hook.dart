import 'dart:async';

typedef UnexpectedErrorReporter =
    void Function(Object error, StackTrace stackTrace);

abstract final class GuardErrorHook {
  static void report(Object error, StackTrace stackTrace) {
    final reporter = Zone.current[GuardErrorHook] as UnexpectedErrorReporter?;
    reporter?.call(error, stackTrace);
  }
}
