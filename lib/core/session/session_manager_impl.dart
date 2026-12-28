import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:rxdart/rxdart.dart';

import '../error/app_exception.dart';
import '../generic/data/async_lock.dart';
import '../services/logger/data/app_logger.dart';
import '../storage/key_value_stores.dart';
import 'session.dart';
import 'session_authority.dart';
import 'session_scope.dart';

@lazySingleton
class SessionManagerImpl implements ISessionManager, ISessionAuthority {
  SessionManagerImpl({
    required ITokenStore tokenStore,
    required IPreferencesStore preferences,
    @ignoreParam bool? clearTokensOnFreshInstall,
  }) : _tokenStore = tokenStore,
       _preferences = preferences,
       _clearTokensOnFreshInstall =
           clearTokensOnFreshInstall ??
           (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS);

  static const Duration hookTimeout = Duration(seconds: 5);
  static const String keychainInitializedKey = 'app.keychain_initialized';
  static const String _name = 'SessionManager';

  final ITokenStore _tokenStore;
  final IPreferencesStore _preferences;
  final bool _clearTokensOnFreshInstall;
  final List<LogoutHook> _logoutHooks = [];
  final AsyncLock _lock = AsyncLock();
  final BehaviorSubject<SessionStatus> _status =
      BehaviorSubject<SessionStatus>.seeded(SessionStatus.unknown);

  int _generation = 0;
  Future<void>? _signingOut;

  @override
  int get generation => _generation;

  @override
  bool get isSigningOut => _signingOut != null;

  @override
  SessionStatus get status => _status.value;

  @override
  Stream<SessionStatus> get statusStream => _status.stream;

  @override
  Future<void> restore() => _lock.synchronized(() async {
    try {
      if (_clearTokensOnFreshInstall &&
          _preferences.getBool(key: keychainInitializedKey) != true) {
        await _tokenStore.clear();
        await _preferences.setBool(key: keychainInitializedKey, value: true);
        _setStatus(SessionStatus.unauthenticated);
        return;
      }
      final tokens = await _tokenStore.read();
      _setStatus(
        tokens == null
            ? SessionStatus.unauthenticated
            : SessionStatus.authenticated,
      );
    } on StorageException catch (e, s) {
      AppLogger.error(
        'Failed to restore session',
        error: e,
        stackTrace: s,
        name: _name,
      );
      if (e.cause is FormatException || e.cause is TypeError) {
        try {
          await _tokenStore.clear();
        } catch (clearError, clearStack) {
          AppLogger.warning(
            'Failed to clear corrupt session tokens',
            error: clearError,
            stackTrace: clearStack,
            name: _name,
          );
        }
      }
      _setStatus(SessionStatus.unauthenticated);
    } catch (e, s) {
      AppLogger.error(
        'Failed to restore session',
        error: e,
        stackTrace: s,
        name: _name,
      );
      _setStatus(SessionStatus.unauthenticated);
    }
  });

  @override
  Future<void> signIn({required AuthTokens tokens}) {
    final targetGeneration = ++_generation;
    return _lock.synchronized(() async {
      if (targetGeneration != _generation) {
        return;
      }
      _signingOut = null;
      await _tokenStore.save(tokens: tokens);
      if (targetGeneration != _generation) {
        return;
      }
      _setStatus(SessionStatus.authenticated);
    });
  }

  @override
  Future<void> signOut() {
    final existing = _signingOut;
    if (existing != null) {
      return existing;
    }
    final signOutGeneration = ++_generation;
    late final Future<void> run;
    run = _lock.synchronized(() => _signOut(signOutGeneration)).whenComplete(
      () {
        if (identical(run, _signingOut)) {
          _signingOut = null;
        }
      },
    );
    return _signingOut = run;
  }

  Future<void> _signOut(int signOutGeneration) async {
    for (final hook in List<LogoutHook>.of(_logoutHooks)) {
      try {
        await hook().timeout(hookTimeout);
      } catch (e, s) {
        AppLogger.error(
          'Logout hook failed',
          error: e,
          stackTrace: s,
          name: _name,
        );
      }
    }
    Object? firstError;
    StackTrace? firstStack;
    var tokensCleared = false;
    try {
      await _tokenStore.clear();
      tokensCleared = true;
    } catch (e, s) {
      firstError = e;
      firstStack = s;
      AppLogger.error(
        'Failed to clear tokens on sign-out',
        error: e,
        stackTrace: s,
        name: _name,
      );
    }
    if (_generation == signOutGeneration) {
      _generation++;
    }
    try {
      await _preferences.removeByPrefix(prefix: SessionScope.keyPrefix);
    } catch (e, s) {
      firstError ??= e;
      firstStack ??= s;
      AppLogger.error(
        'Failed to clear session preferences on sign-out',
        error: e,
        stackTrace: s,
        name: _name,
      );
    } finally {
      if (tokensCleared) {
        _setStatus(SessionStatus.unauthenticated);
      }
    }
    if (firstError != null) {
      Error.throwWithStackTrace(firstError, firstStack!);
    }
  }

  @override
  Future<bool> saveRefreshedTokens({
    required int generation,
    required AuthTokens tokens,
  }) {
    if (_signingOut != null || generation != _generation) {
      return Future<bool>.value(false);
    }
    return _lock.synchronized(() async {
      if (_signingOut != null || generation != _generation) {
        return false;
      }
      await _tokenStore.save(tokens: tokens);
      return _signingOut == null && generation == _generation;
    });
  }

  @override
  Future<void> expire({required int generation}) {
    if (_signingOut != null || generation != _generation) {
      return Future<void>.value();
    }
    return signOut();
  }

  @override
  void registerLogoutHook({required LogoutHook hook}) => _logoutHooks.add(hook);

  void _setStatus(SessionStatus status) {
    if (_status.value != status) {
      _status.add(status);
    }
  }

  @disposeMethod
  Future<void> dispose() => _status.close();
}
