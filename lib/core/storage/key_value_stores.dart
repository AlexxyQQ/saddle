abstract interface class ISecureStore {
  Future<String?> read({required String key});
  Future<void> write({required String key, required String value});
  Future<void> delete({required String key});
  Future<void> deleteAll();
}

abstract interface class IPreferencesStore {
  String? getString({required String key});
  Future<void> setString({required String key, required String value});

  bool? getBool({required String key});
  Future<void> setBool({required String key, required bool value});

  Future<void> remove({required String key});

  Future<void> removeByPrefix({required String prefix});

  Future<void> clear();
}
