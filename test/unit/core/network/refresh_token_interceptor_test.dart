import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/network/api_client.dart';
import 'package:saddle/core/network/dio_api_client.dart';
import 'package:saddle/core/network/interceptors/auth_interceptor.dart';
import 'package:saddle/core/network/interceptors/refresh_token_interceptor.dart';
import 'package:saddle/core/network/network_constants.dart';
import 'package:saddle/core/network/token_refresher.dart';
import 'package:saddle/core/session/session.dart';
import 'package:saddle/core/session/session_authority.dart';
import 'package:saddle/core/session/session_manager_impl.dart';

import '../../../helpers/in_memory_preferences_store.dart';
import 'helpers/fake_http_adapter.dart';

class _MockRefresher extends Mock implements ITokenRefresher {}

class _InMemoryTokenStore implements ITokenStore {
  _InMemoryTokenStore(this.tokens);

  AuthTokens? tokens;

  @override
  Future<AuthTokens?> read() async => tokens;

  @override
  Future<void> save({required AuthTokens tokens}) async => this.tokens = tokens;

  @override
  Future<void> clear() async => tokens = null;
}

const _baseUrl = 'https://api.example.com/';

void main() {
  late FakeHttpAdapter adapter;
  late _InMemoryTokenStore tokenStore;
  late SessionManagerImpl sessionManager;
  late _MockRefresher refresher;
  late IApiClient client;

  Future<void> Function()? beforeResponse;

  setUp(() {
    beforeResponse = null;
    adapter = FakeHttpAdapter((options) async {
      await beforeResponse?.call();
      final auth = options.headers[AuthHeader.name];
      return auth == 'Bearer new'
          ? jsonBody({'ok': true}, 200)
          : jsonBody({'message': 'expired'}, 401);
    });
    tokenStore = _InMemoryTokenStore(
      const AuthTokens(accessToken: 'old', refreshToken: 'r1'),
    );
    sessionManager = SessionManagerImpl(
      tokenStore: tokenStore,
      preferences: InMemoryPreferencesStore(),
    );
    addTearDown(sessionManager.dispose);
    refresher = _MockRefresher();

    final retryDio = Dio(BaseOptions(baseUrl: _baseUrl))
      ..httpClientAdapter = adapter;
    final dio = Dio(BaseOptions(baseUrl: _baseUrl))
      ..httpClientAdapter = adapter
      ..interceptors.addAll([
        AuthInterceptor(
          authority: sessionManager,
          tokenStore: tokenStore,
          baseUrl: _baseUrl,
        ),
        RefreshTokenInterceptor(
          tokenStore: tokenStore,
          authority: sessionManager,
          refresher: refresher,
          retryDio: retryDio,
        ),
      ]);
    client = DioApiClient(dio: dio);
  });

  test('refreshes once for concurrent 401s and retries each request', () async {
    final refreshStarted = Completer<void>();
    final refreshGate = Completer<AuthTokens>();
    when(() => refresher.refresh(refreshToken: 'r1')).thenAnswer((_) {
      refreshStarted.complete();
      return refreshGate.future;
    });

    final results = Future.wait([
      for (var i = 0; i < 3; i++)
        client.get('items/$i', decode: Decoders.object),
    ]);
    await refreshStarted.future;
    await pumpEventQueue();
    refreshGate.complete(
      const AuthTokens(accessToken: 'new', refreshToken: 'r2'),
    );

    expect(await results, everyElement({'ok': true}));
    verify(() => refresher.refresh(refreshToken: 'r1')).called(1);
    expect(tokenStore.tokens?.accessToken, 'new');
    expect(tokenStore.tokens?.refreshToken, 'r2');
  });

  test('late 401 never replays under a replacement account', () async {
    final sent = Completer<void>();
    final release = Completer<void>();
    beforeResponse = () {
      if (!sent.isCompleted) {
        sent.complete();
      }
      return release.future;
    };
    final request = expectLater(
      client.get('items', decode: Decoders.object),
      throwsA(isA<UnauthorizedException>()),
    );
    await sent.future;
    await sessionManager.signIn(tokens: const AuthTokens(accessToken: 'new'));
    release.complete();
    await request;
    expect(adapter.requests, hasLength(1));
    verifyNever(
      () => refresher.refresh(refreshToken: any(named: 'refreshToken')),
    );
  });

  for (final rejected in [true, false]) {
    test(
      'account switch during refresh preserves new session (rejected=$rejected)',
      () async {
        final started = Completer<void>();
        final result = Completer<AuthTokens>();
        when(() => refresher.refresh(refreshToken: 'r1')).thenAnswer((_) {
          started.complete();
          return result.future;
        });
        final request = expectLater(
          client.get('items', decode: Decoders.object),
          throwsA(isA<UnauthorizedException>()),
        );
        await started.future;
        await sessionManager.signIn(
          tokens: const AuthTokens(accessToken: 'replacement'),
        );
        if (rejected) {
          result.completeError(const UnauthorizedException());
        } else {
          result.complete(const AuthTokens(accessToken: 'stale'));
        }
        await request;
        expect(tokenStore.tokens?.accessToken, 'replacement');
        expect(sessionManager.status, SessionStatus.authenticated);
        expect(adapter.requests, hasLength(1));
      },
    );
  }

  test('transient refresh failure preserves tokens', () async {
    when(
      () => refresher.refresh(refreshToken: 'r1'),
    ).thenThrow(const NetworkException());
    await expectLater(
      client.get('items', decode: Decoders.object),
      throwsA(isA<NetworkException>()),
    );
    expect(tokenStore.tokens?.accessToken, 'old');
  });

  test('refresh failure signs out and throws UnauthorizedException', () async {
    when(
      () => refresher.refresh(refreshToken: any(named: 'refreshToken')),
    ).thenThrow(const UnauthorizedException());

    await expectLater(
      client.get('items', decode: Decoders.object),
      throwsA(isA<UnauthorizedException>()),
    );
    expect(sessionManager.status, SessionStatus.unauthenticated);
    expect(tokenStore.tokens, isNull);
  });

  test('no refresh token -> sign out without calling the refresher', () async {
    tokenStore.tokens = const AuthTokens(accessToken: 'old');

    await expectLater(
      client.get('items', decode: Decoders.object),
      throwsA(isA<UnauthorizedException>()),
    );
    verifyNever(
      () => refresher.refresh(refreshToken: any(named: 'refreshToken')),
    );
    expect(sessionManager.status, SessionStatus.unauthenticated);
  });

  test('signed-out user gets a plain UnauthorizedException', () async {
    tokenStore.tokens = null;

    await expectLater(
      client.get('items', decode: Decoders.object),
      throwsA(isA<UnauthorizedException>()),
    );
    verifyNever(
      () => refresher.refresh(refreshToken: any(named: 'refreshToken')),
    );
  });

  test('401 from a foreign host is not refreshed', () async {
    await expectLater(
      client.get('https://other.example.org/x', decode: Decoders.object),
      throwsA(isA<UnauthorizedException>()),
    );
    verifyNever(
      () => refresher.refresh(refreshToken: any(named: 'refreshToken')),
    );
  });

  test('a request marked as the refresh request is never refreshed', () async {
    final dio = Dio(BaseOptions(baseUrl: _baseUrl))
      ..httpClientAdapter = adapter
      ..interceptors.addAll([
        AuthInterceptor(
          authority: sessionManager,
          tokenStore: tokenStore,
          baseUrl: _baseUrl,
        ),
        RefreshTokenInterceptor(
          tokenStore: tokenStore,
          authority: sessionManager,
          refresher: refresher,
          retryDio: Dio(),
        ),
      ]);

    await expectLater(
      dio.post<Object?>(
        'auth/refresh',
        options: Options(extra: {RequestExtras.isRefreshRequest: true}),
      ),
      throwsA(isA<DioException>()),
    );
    verifyNever(
      () => refresher.refresh(refreshToken: any(named: 'refreshToken')),
    );
  });

  test(
    'transient refresh failure is single-flighted without stampede',
    () async {
      final started = Completer<void>();
      final gate = Completer<AuthTokens>();
      when(() => refresher.refresh(refreshToken: 'r1')).thenAnswer((_) {
        started.complete();
        return gate.future;
      });

      final requests = [
        for (var i = 0; i < 3; i++)
          expectLater(
            client.get('items/$i', decode: Decoders.object),
            throwsA(isA<NetworkException>()),
          ),
      ];
      await started.future;
      await pumpEventQueue();
      gate.completeError(const NetworkException());
      await Future.wait(requests);

      verify(() => refresher.refresh(refreshToken: 'r1')).called(1);
      expect(tokenStore.tokens?.accessToken, 'old');
    },
  );

  test('retries run in parallel after a single refresh', () async {
    when(() => refresher.refresh(refreshToken: 'r1')).thenAnswer(
      (_) async => const AuthTokens(accessToken: 'new', refreshToken: 'r2'),
    );
    final bothRetried = Completer<void>();
    var activeRetries = 0;
    adapter.handler = (options) async {
      if (options.headers[AuthHeader.name] == 'Bearer new') {
        activeRetries++;
        if (activeRetries == 2 && !bothRetried.isCompleted) {
          bothRetried.complete();
        }
        await bothRetried.future.timeout(const Duration(seconds: 2));
        return jsonBody({'ok': true}, 200);
      }
      return jsonBody({'message': 'expired'}, 401);
    };

    final results = await Future.wait([
      client.get('items/1', decode: Decoders.object),
      client.get('items/2', decode: Decoders.object),
    ]);

    expect(results, everyElement({'ok': true}));
    verify(() => refresher.refresh(refreshToken: 'r1')).called(1);
  });

  for (final terminal in [
    const ValidationException(),
    const ForbiddenException(),
  ]) {
    test(
      'terminal refresh error ${terminal.runtimeType} expires session',
      () async {
        when(() => refresher.refresh(refreshToken: 'r1')).thenThrow(terminal);

        await expectLater(
          client.get('items', decode: Decoders.object),
          throwsA(isA<AppException>()),
        );
        expect(sessionManager.status, SessionStatus.unauthenticated);
        expect(tokenStore.tokens, isNull);
      },
    );
  }

  test('expire failure does not swallow original auth exception', () async {
    final authority = _FailingExpireAuthority(generation: 1);
    final localDio = Dio(BaseOptions(baseUrl: _baseUrl))
      ..httpClientAdapter = adapter
      ..interceptors.addAll([
        AuthInterceptor(
          authority: authority,
          tokenStore: tokenStore,
          baseUrl: _baseUrl,
        ),
        RefreshTokenInterceptor(
          tokenStore: tokenStore,
          authority: authority,
          refresher: refresher,
          retryDio: Dio(BaseOptions(baseUrl: _baseUrl))
            ..httpClientAdapter = adapter,
        ),
      ]);
    final localClient = DioApiClient(dio: localDio);
    when(
      () => refresher.refresh(refreshToken: 'r1'),
    ).thenThrow(const UnauthorizedException());

    await expectLater(
      localClient.get('items', decode: Decoders.object),
      throwsA(isA<UnauthorizedException>()),
    );
  });

  test('clones FormData before retrying after refresh', () async {
    when(() => refresher.refresh(refreshToken: 'r1')).thenAnswer(
      (_) async => const AuthTokens(accessToken: 'new', refreshToken: 'r2'),
    );
    final original = FormData.fromMap({'name': 'doc'});
    final seenBodies = <FormData>[];
    adapter.handler = (options) async {
      final data = options.data;
      if (data is FormData) {
        seenBodies.add(data);
        if (!data.isFinalized) {
          data.finalize();
        }
      }
      return options.headers[AuthHeader.name] == 'Bearer new'
          ? jsonBody({'ok': true}, 200)
          : jsonBody({'message': 'expired'}, 401);
    };

    final result = await client.post(
      'upload',
      body: original,
      decode: Decoders.object,
    );

    expect(result, {'ok': true});
    expect(seenBodies, hasLength(2));
    expect(seenBodies[1], isNot(same(seenBodies[0])));
  });

  test('does not retry a Stream request body', () async {
    final stream = Stream<List<int>>.value(Uint8List.fromList([1, 2, 3]));

    await expectLater(
      client.post('upload', body: stream, decode: Decoders.object),
      throwsA(isA<UnauthorizedException>()),
    );
    verifyNever(
      () => refresher.refresh(refreshToken: any(named: 'refreshToken')),
    );
    expect(adapter.requests, hasLength(1));
  });

  test('replaces lowercase authorization header on retry', () async {
    when(() => refresher.refresh(refreshToken: 'r1')).thenAnswer(
      (_) async => const AuthTokens(accessToken: 'new', refreshToken: 'r2'),
    );
    final localDio = Dio(BaseOptions(baseUrl: _baseUrl))
      ..httpClientAdapter = adapter
      ..interceptors.add(
        RefreshTokenInterceptor(
          tokenStore: tokenStore,
          authority: sessionManager,
          refresher: refresher,
          retryDio: Dio(BaseOptions(baseUrl: _baseUrl))
            ..httpClientAdapter = adapter,
        ),
      );
    adapter.handler = (options) async {
      final authKeys = options.headers.keys.where(
        (key) => key.toLowerCase() == 'authorization',
      );
      final hasNew = options.headers[AuthHeader.name] == 'Bearer new';
      return hasNew && authKeys.length == 1
          ? jsonBody({'ok': true}, 200)
          : jsonBody({'message': 'expired'}, 401);
    };

    final response = await localDio.get<Object?>(
      'items',
      options: Options(
        headers: {'authorization': 'Bearer old'},
        extra: {RequestExtras.sessionGeneration: sessionManager.generation},
      ),
    );
    expect(response.statusCode, 200);
  });
}

class _FailingExpireAuthority implements ISessionAuthority {
  _FailingExpireAuthority({required this.generation});

  @override
  final int generation;

  @override
  bool get isSigningOut => false;

  @override
  Future<bool> saveRefreshedTokens({
    required int generation,
    required AuthTokens tokens,
  }) async => true;

  @override
  Future<void> expire({required int generation}) async {
    throw const StorageException(debugMessage: 'disk error');
  }
}
