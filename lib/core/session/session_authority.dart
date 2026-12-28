import 'session.dart';

abstract interface class ISessionAuthority {
  int get generation;

  bool get isSigningOut;

  Future<bool> saveRefreshedTokens({
    required int generation,
    required AuthTokens tokens,
  });

  Future<void> expire({required int generation});
}
