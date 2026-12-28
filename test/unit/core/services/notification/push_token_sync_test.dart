import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rxdart/rxdart.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/logger/domain/logger_service.dart';
import 'package:saddle/core/services/notification/data/notification_preferences.dart';
import 'package:saddle/core/services/notification/data/push/push_messaging_client.dart';
import 'package:saddle/core/services/notification/data/push_token_sync.dart';
import 'package:saddle/core/services/notification/domain/push_token_repository.dart';
import 'package:saddle/core/session/session.dart';

class _MockPush extends Mock implements IPushMessagingClient {}

class _MockTokens extends Mock implements IPushTokenRepository {}

class _MockSession extends Mock implements ISessionManager {}

class _MockSettings extends Mock implements NotificationPreferences {}

class _MockLogger extends Mock implements ILoggerService {}

void main() {
  const token = 'device-token';

  late _MockPush push;
  late _MockTokens tokens;
  late _MockSession session;
  late _MockSettings settings;
  late _MockLogger logger;
  late BehaviorSubject<SessionStatus> statuses;
  late StreamController<String> refreshes;
  late PushTokenSync sync;
  String? pending;

  setUp(() {
    push = _MockPush();
    tokens = _MockTokens();
    session = _MockSession();
    settings = _MockSettings();
    logger = _MockLogger();
    statuses = BehaviorSubject<SessionStatus>.seeded(
      SessionStatus.authenticated,
    );
    refreshes = StreamController<String>.broadcast();

    when(() => session.status).thenAnswer((_) => statuses.value);
    when(() => session.statusStream).thenAnswer((_) => statuses.stream);
    when(() => settings.areEnabled).thenReturn(true);
    pending = null;
    when(() => settings.pendingUnregisterToken).thenAnswer((_) => pending);
    when(
      () => settings.setPendingUnregisterToken(value: any(named: 'value')),
    ).thenAnswer((invocation) async {
      pending = invocation.namedArguments[#value] as String?;
    });
    when(() => push.getToken()).thenAnswer((_) async => token);
    when(() => push.deleteToken()).thenAnswer((_) async {});
    when(() => push.onTokenRefresh).thenAnswer((_) => refreshes.stream);
    when(
      () => tokens.register(token: any(named: 'token')),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => tokens.unregister(token: any(named: 'token')),
    ).thenAnswer((_) async => const Right(null));

    sync = PushTokenSync(
      push: push,
      tokens: tokens,
      session: session,
      settings: settings,
      logger: logger,
    );
  });

  tearDown(() async {
    await sync.dispose();
    await statuses.close();
    await refreshes.close();
  });

  test('start while signed in registers the token exactly once', () async {
    sync.start();
    await pumpEventQueue();

    verify(() => tokens.register(token: token)).called(1);
  });

  test('concurrent syncs share one request', () async {
    final gate = Completer<String?>();
    when(() => push.getToken()).thenAnswer((_) => gate.future);

    final first = sync.sync();
    final second = sync.sync();
    expect(second, same(first));
    gate.complete(token);
    await Future.wait([first, second]);

    verify(() => tokens.register(token: token)).called(1);
  });

  test('an already registered token is not sent again', () async {
    await sync.sync();
    await sync.sync();

    verify(() => tokens.register(token: token)).called(1);
  });

  test('signing in registers the token', () async {
    statuses.add(SessionStatus.unauthenticated);
    sync.start();
    await pumpEventQueue();
    verifyNever(() => tokens.register(token: any(named: 'token')));

    statuses.add(SessionStatus.authenticated);
    await pumpEventQueue();

    verify(() => tokens.register(token: token)).called(1);
  });

  test('nothing is registered while notifications are disabled', () async {
    when(() => settings.areEnabled).thenReturn(false);

    await sync.sync();

    verifyNever(() => tokens.register(token: any(named: 'token')));
  });

  test('a refreshed token is registered while signed in', () async {
    sync.start();
    await pumpEventQueue();

    refreshes.add('new-token');
    await pumpEventQueue();

    verify(() => tokens.register(token: 'new-token')).called(1);
  });

  group('logout hook', () {
    Future<LogoutHook> startAndCaptureHook() async {
      sync.start();
      await pumpEventQueue();
      return verify(
            () => session.registerLogoutHook(hook: captureAny(named: 'hook')),
          ).captured.single
          as LogoutHook;
    }

    test('unregisters and deletes the token', () async {
      final hook = await startAndCaptureHook();

      await hook();

      verify(() => tokens.unregister(token: token)).called(1);
      verify(() => push.deleteToken()).called(1);
    });

    test('still deletes the token when unregistering fails', () async {
      when(
        () => tokens.unregister(token: any(named: 'token')),
      ).thenAnswer((_) async => const Left(Failure.unknown()));
      final hook = await startAndCaptureHook();

      await hook();

      verify(() => push.deleteToken()).called(1);
      verify(() => logger.error(any())).called(1);
    });
  });

  test('start is idempotent: one subscription, one logout hook', () async {
    sync
      ..start()
      ..start();
    await pumpEventQueue();

    verify(() => tokens.register(token: token)).called(1);
    verify(
      () => session.registerLogoutHook(hook: any(named: 'hook')),
    ).called(1);
  });

  test('start works again after dispose without a second hook', () async {
    sync.start();
    await sync.dispose();
    await sync.dispose();
    sync.start();
    await pumpEventQueue();

    verify(
      () => session.registerLogoutHook(hook: any(named: 'hook')),
    ).called(1);
    refreshes.add('after-restart');
    await pumpEventQueue();
    verify(() => tokens.register(token: 'after-restart')).called(1);
  });

  group('register vs unregister race', () {
    test('logout waits for an in-flight register and cleans it up', () async {
      final gate = Completer<Either<Failure, void>>();
      when(
        () => tokens.register(token: any(named: 'token')),
      ).thenAnswer((_) => gate.future);

      final syncing = sync.sync();
      await pumpEventQueue();
      final loggingOut = sync.unregisterAndDelete();
      await pumpEventQueue();
      verifyNever(() => tokens.unregister(token: any(named: 'token')));

      gate.complete(const Right(null));
      await Future.wait([syncing, loggingOut]);

      verifyInOrder([
        () => tokens.register(token: token),
        () => tokens.unregister(token: token),
        () => push.deleteToken(),
      ]);
    });

    test('a refresh queued before logout is discarded', () async {
      sync.start();
      await pumpEventQueue();
      clearInteractions(tokens);
      final gate = Completer<String?>();
      when(() => push.getToken()).thenAnswer((_) => gate.future);
      final syncing = sync.sync();
      await pumpEventQueue();
      refreshes.add('stale-refresh');
      await pumpEventQueue();
      final loggingOut = sync.unregisterAndDelete();
      gate.complete(null);
      await Future.wait([syncing, loggingOut]);
      await pumpEventQueue();

      verifyNever(() => tokens.register(token: 'stale-refresh'));
    });
  });

  group('offline logout', () {
    test(
      'a failed unregister is persisted and replayed on next sync',
      () async {
        when(
          () => tokens.unregister(token: any(named: 'token')),
        ).thenAnswer((_) async => const Left(Failure.unknown()));
        await sync.sync();
        await sync.unregisterAndDelete();

        expect(pending, token);
        verify(() => push.deleteToken()).called(1);

        when(
          () => tokens.unregister(token: any(named: 'token')),
        ).thenAnswer((_) async => const Right(null));
        when(() => push.getToken()).thenAnswer((_) async => 'new-token');
        await sync.sync();

        verify(() => tokens.unregister(token: token)).called(2);
        expect(pending, isNull);
        verify(() => tokens.register(token: 'new-token')).called(1);
      },
    );

    test('a thrown unregister is persisted too', () async {
      when(
        () => tokens.unregister(token: any(named: 'token')),
      ).thenThrow(StateError('offline'));
      await sync.unregisterAndDelete();

      expect(pending, token);
      verify(() => push.deleteToken()).called(1);
    });

    test('replay waits until the user is signed in again', () async {
      pending = 'old-token';
      statuses.add(SessionStatus.unauthenticated);

      await sync.sync();
      verifyNever(() => tokens.unregister(token: any(named: 'token')));

      statuses.add(SessionStatus.authenticated);
      await sync.sync();
      verify(() => tokens.unregister(token: 'old-token')).called(1);
      expect(pending, isNull);
    });

    test('a failed replay keeps the pending token', () async {
      pending = 'old-token';
      when(
        () => tokens.unregister(token: any(named: 'token')),
      ).thenAnswer((_) async => const Left(Failure.unknown()));

      await sync.sync();

      expect(pending, 'old-token');
    });
  });
}
