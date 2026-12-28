import 'dart:async';

import 'app_exception.dart';
import 'failure.dart';
import 'guard.dart';
import 'guard_error_hook.dart';

Stream<T> guardStream<T>(Stream<T> source) => source.transform(
  StreamTransformer<T, T>.fromHandlers(
    handleError: (error, stack, sink) {
      if (error is Failure) {
        sink.addError(error, stack);
        return;
      }
      if (error is AppException) {
        if (error is ParseException ||
            error is StorageException ||
            error is UnknownException) {
          GuardErrorHook.report(error.cause ?? error, stack);
        }
        sink.addError(mapExceptionToFailure(error), stack);
        return;
      }
      GuardErrorHook.report(error, stack);
      sink.addError(const Failure.unknown(), stack);
    },
  ),
);
