import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/session/secure_token_store.dart';
import 'package:saddle/core/session/session.dart';
import 'package:saddle/core/storage/key_value_stores.dart';

class _InMemorySecureStore implements ISecureStore {
  final Map<String, String> values = {};
  int reads = 0;

  @override
  Future<String?> read({required String key}) async {
    reads++;
    return values[key];
  }

  @override
  Future<void> write({required String key, required String value}) async =>
      values[key] = value;

  @override
  Future<void> delete({required String key}) async => values.remove(key);

  @override
  Future<void> deleteAll() async => values.clear();
}

void main() {
  late _InMemorySecureStore secure;
  late SecureTokenStore store;

  setUp(() {
    secure = _InMemorySecureStore();
    store = SecureTokenStore(secureStore: secure);
  });

  test('persists the complete pair in one record', () async {
    await store.save(
      tokens: const AuthTokens(accessToken: 'a', refreshToken: 'r'),
    );
    expect(secure.values, {
      SecureTokenStore.pairKey: '{"access":"a","refresh":"r"}',
    });
  });

  test('read returns null when nothing is stored', () async {
    expect(await store.read(), isNull);
  });

  test('read restores tokens from storage and caches them', () async {
    secure.values[SecureTokenStore.pairKey] = '{"access":"a","refresh":"r"}';

    final tokens = await store.read();
    await store.read();

    expect(tokens?.accessToken, 'a');
    expect(tokens?.refreshToken, 'r');
    expect(secure.reads, 1);
  });

  test('saving without refresh token removes the old one', () async {
    await store.save(
      tokens: const AuthTokens(accessToken: 'a', refreshToken: 'r'),
    );
    await store.save(tokens: const AuthTokens(accessToken: 'b'));
    expect(
      secure.values[SecureTokenStore.pairKey],
      '{"access":"b","refresh":null}',
    );
    expect((await store.read())?.accessToken, 'b');
  });

  test('clear removes both keys', () async {
    await store.save(
      tokens: const AuthTokens(accessToken: 'a', refreshToken: 'r'),
    );
    await store.clear();
    expect(secure.values, isEmpty);
    expect(await store.read(), isNull);
  });

  test('AuthTokens.toString never prints tokens', () {
    expect(
      const AuthTokens(accessToken: 'secret').toString(),
      isNot(contains('secret')),
    );
  });

  test('read clears stale cache when storage becomes empty', () async {
    await store.save(
      tokens: const AuthTokens(accessToken: 'a', refreshToken: 'r'),
    );
    secure.values.clear();
    final fresh = SecureTokenStore(secureStore: secure);
    expect(await fresh.read(), isNull);
  });

  test('read throws StorageException for corrupt JSON payload', () async {
    secure.values[SecureTokenStore.pairKey] = '{bad-json';
    await expectLater(
      store.read(),
      throwsA(
        isA<StorageException>().having(
          (e) => e.cause,
          'cause',
          isA<FormatException>(),
        ),
      ),
    );
  });

  test('read treats empty accessToken as absent', () async {
    secure.values[SecureTokenStore.pairKey] = '{"access":"","refresh":"r"}';
    expect(await store.read(), isNull);
  });
}
