import 'dart:convert';

import '../../error/app_exception.dart';
import '../../storage/key_value_stores.dart';
import 'async_lock.dart';

class JsonCollectionStore<T> {
  JsonCollectionStore({
    required IPreferencesStore store,
    required this.key,
    required this.idOf,
    required this.toJson,
    required this.fromJson,
  }) : _store = store,
       _lock = _locks.putIfAbsent(key, AsyncLock.new);

  static final Map<String, AsyncLock> _locks = {};

  final IPreferencesStore _store;
  final AsyncLock _lock;

  final String key;
  final String Function(T item) idOf;
  final Map<String, dynamic> Function(T item) toJson;
  final T Function(Map<String, dynamic> json) fromJson;

  Future<List<T>> readAll() =>
      _lock.synchronized(() => _read().values.toList());

  Future<T> read({required String id}) => _lock.synchronized(() {
    final item = _read()[id];
    if (item == null) {
      throw CacheMissException(debugMessage: '$key: no item with requested id');
    }
    return item;
  });

  Future<void> upsert({required T item}) => upsertAll(items: [item]);

  Future<void> upsertAll({required Iterable<T> items}) =>
      _lock.synchronized(() async {
        final current = _read();
        for (final item in items) {
          current[idOf(item)] = item;
        }
        await _write(current);
      });

  Future<void> replaceAll({required Iterable<T> items}) => _lock.synchronized(
    () => _write({for (final item in items) idOf(item): item}),
  );

  Future<bool> delete({required String id}) => _lock.synchronized(() async {
    final current = _read();
    if (current.remove(id) == null) {
      return false;
    }
    await _write(current);
    return true;
  });

  Future<void> clear() => _lock.synchronized(() => _store.remove(key: key));

  Map<String, T> _read() {
    final raw = _store.getString(key: key);
    if (raw == null || raw.isEmpty) {
      return {};
    }
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final items = decoded.map((e) => fromJson(e as Map<String, dynamic>));
      return {for (final item in items) idOf(item): item};
    } on Object catch (e, s) {
      Error.throwWithStackTrace(_unreadable(e), s);
    }
  }

  Future<void> _write(Map<String, T> items) {
    final String encoded;
    try {
      encoded = jsonEncode(items.values.map(toJson).toList());
    } on JsonUnsupportedObjectError catch (e) {
      throw StorageException(
        debugMessage: '$key: item could not be encoded',
        cause: e,
      );
    }
    return _store.setString(key: key, value: encoded);
  }

  StorageException _unreadable(Object cause) => StorageException(
    debugMessage: '$key: stored collection is unreadable',
    cause: cause,
  );
}
