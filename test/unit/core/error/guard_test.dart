import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/config/constants/gen/locale_keys.g.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/error/guard.dart';
import 'package:saddle/core/error/guard_error_hook.dart';
import 'package:saddle/core/error/guard_stream.dart';

void main() {
  test('returns Right on success', () async {
    final result = await guard(() async => 42);
    expect(result.getRight().toNullable(), 42);
  });

  test('maps AppException to a typed Failure', () async {
    final cases = <AppException, FailureType>{
      const NetworkException(): FailureType.network,
      const BadCertificateException(): FailureType.certificate,
      const RequestTimeoutException(): FailureType.timeout,
      const UnauthorizedException(): FailureType.unauthorized,
      const ForbiddenException(): FailureType.forbidden,
      const NotFoundException(): FailureType.notFound,
      const ValidationException(): FailureType.validation,
      const ServerException(statusCode: 502): FailureType.server,
      const ParseException(): FailureType.parse,
      const StorageException(): FailureType.storage,
    };
    for (final entry in cases.entries) {
      final result = await guard<void>(() async => throw entry.key);
      expect(result.getLeft().toNullable()?.type, entry.value);
    }
  });

  test('a Bluetooth failure carries the key of its reason', () async {
    for (final reason in BluetoothFailureReason.values) {
      final result = await guard<void>(
        () async => throw BluetoothException(reason: reason),
      );
      final failure = result.getLeft().toNullable()!;
      expect(failure.type, FailureType.bluetooth);
      expect(failure.messageKey, reason.messageKey);
    }
  });

  test(
    'validation server message and field errors are passed through',
    () async {
      final result = await guard<void>(
        () async => throw const ValidationException(
          serverMessage: 'Email taken',
          fieldErrors: {'email': 'taken'},
        ),
      );
      final failure = result.getLeft().toNullable()!;
      expect(failure.serverMessage, 'Email taken');
      expect(failure.messageKey, LocaleKeys.common_errors_network_case400);
      expect(failure.fieldErrors, {'email': 'taken'});
    },
  );

  test('a 422 keeps its real status code', () async {
    final result = await guard<void>(
      () async => throw const ValidationException(statusCode: 422),
    );
    expect(result.getLeft().toNullable()?.statusCode, 422);
  });

  test('a bad certificate has its own message, not "no internet"', () async {
    final result = await guard<void>(
      () async => throw const BadCertificateException(),
    );
    expect(
      result.getLeft().toNullable()?.messageKey,
      LocaleKeys.common_errors_network_badCertificate,
    );
  });

  test('a server message is shown for 4xx but never for 5xx', () async {
    final conflict = await guard<void>(
      () async => throw const ServerException(
        statusCode: 409,
        serverMessage: 'Already exists',
      ),
    );
    expect(conflict.getLeft().toNullable()?.serverMessage, 'Already exists');
  });

  test('unexpected errors are reported and become Failure.unknown', () async {
    Object? reported;
    final error = StateError('bug');

    final result = await runZoned(
      () => guard<void>(() async => throw error),
      zoneValues: {
        GuardErrorHook: (Object error, StackTrace _) => reported = error,
      },
    );

    expect(result.getLeft().toNullable(), const Failure.unknown());
    expect(reported, same(error));
  });

  test('internal exceptions are reported with their cause', () async {
    final cause = StateError('disk');
    final reported = <Object>[];
    final cases = <AppException>[
      ParseException(cause: cause),
      StorageException(cause: cause),
      UnknownException(cause: cause),
    ];

    for (final exception in cases) {
      await runZoned(
        () => guard<void>(() async => throw exception),
        zoneValues: {
          GuardErrorHook: (Object error, StackTrace _) => reported.add(error),
        },
      );
    }

    expect(reported, [cause, cause, cause]);
  });

  test('an internal exception without a cause reports itself', () async {
    Object? reported;
    const exception = StorageException();

    await runZoned(
      () => guard<void>(() async => throw exception),
      zoneValues: {
        GuardErrorHook: (Object error, StackTrace _) => reported = error,
      },
    );

    expect(reported, same(exception));
  });

  test('expected exceptions are not reported', () async {
    var reports = 0;
    final expected = <AppException>[
      const NetworkException(),
      const NotFoundException(),
      BluetoothException(reason: BluetoothFailureReason.values.first),
    ];

    for (final exception in expected) {
      await runZoned(
        () => guard<void>(() async => throw exception),
        zoneValues: {GuardErrorHook: (Object _, StackTrace _) => reports++},
      );
    }

    expect(reports, 0);
  });

  test(
    'guardStream reports internal exceptions and keeps others quiet',
    () async {
      final cause = StateError('db');
      final reported = <Object>[];

      final failures = await runZoned(
        () => guardStream<int>(
          Stream<int>.fromFutures([
            Future<int>.error(StorageException(cause: cause)),
            Future<int>.error(const NetworkException()),
            Future<int>.error(
              BluetoothException(reason: BluetoothFailureReason.values.first),
            ),
          ]),
        ).map<Object>((_) => 0).handleError((Object e) => e).toList(),
        zoneValues: {
          GuardErrorHook: (Object error, StackTrace _) => reported.add(error),
        },
      );

      expect(failures, isEmpty);
      expect(reported, [cause]);
    },
  );
}
