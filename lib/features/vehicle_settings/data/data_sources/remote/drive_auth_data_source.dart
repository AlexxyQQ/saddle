abstract interface class IDriveAuthDataSource {
  bool get isConfigured;

  String? get email;

  Future<String?> restore();

  Future<String> connect();

  Future<void> signOut();

  Future<String> accessToken({
    required bool interactive,
    required String account,
  });

  Future<void> clearToken({required String token});
}
