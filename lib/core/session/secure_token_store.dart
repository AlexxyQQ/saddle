import 'dart:convert';

import 'package:injectable/injectable.dart';

import '../error/app_exception.dart';
import '../generic/data/async_lock.dart';
import '../storage/key_value_stores.dart';
import 'session.dart';

@LazySingleton(as: ITokenStore)
class SecureTokenStore implements ITokenStore {
  SecureTokenStore({required ISecureStore secureStore})
    : _secureStore = secureStore;

  static const String pairKey = 'auth.token_pair';

  final ISecureStore _secureStore;
  final AsyncLock _lock = AsyncLock();

  AuthTokens? _cache;
  bool _loaded = false;

  @override
  Future<AuthTokens?> read() => _lock.synchronized(() async {
    if (_loaded) {
      return _cache;
    }
    final pair = await _secureStore.read(key: pairKey);
    if (pair == null) {
      _cache = null;
    } else {
      try {
        final data = jsonDecode(pair) as Map<String, dynamic>;
        final accessToken = data['access'] as String;
        final refreshToken = data['refresh'] as String?;
        _cache = accessToken.isEmpty
            ? null
            : AuthTokens(
                accessToken: accessToken,
                refreshToken: refreshToken == null || refreshToken.isEmpty
                    ? null
                    : refreshToken,
              );
      } catch (e, s) {
        _cache = null;
        Error.throwWithStackTrace(
          StorageException(
            debugMessage:
                'SecureTokenStore.read($pairKey) could not decode payload',
            cause: e,
          ),
          s,
        );
      }
    }
    _loaded = true;
    return _cache;
  });

  @override
  Future<void> save({required AuthTokens tokens}) =>
      _lock.synchronized(() async {
        _loaded = false;
        await _secureStore.write(
          key: pairKey,
          value: jsonEncode({
            'access': tokens.accessToken,
            'refresh': tokens.refreshToken,
          }),
        );
        _cache = tokens;
        _loaded = true;
      });

  @override
  Future<void> clear() => _lock.synchronized(() async {
    await _secureStore.delete(key: pairKey);
    _cache = null;
    _loaded = true;
  });
}
