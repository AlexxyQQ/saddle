import 'enums/session_status.dart';

export 'enums/session_status.dart';

final class AuthTokens {
  const AuthTokens({required this.accessToken, this.refreshToken});

  final String accessToken;
  final String? refreshToken;

  @override
  String toString() => 'AuthTokens(<redacted>)';
}

abstract interface class ITokenStore {
  Future<AuthTokens?> read();
  Future<void> save({required AuthTokens tokens});
  Future<void> clear();
}

typedef LogoutHook = Future<void> Function();

abstract interface class ISessionManager {
  SessionStatus get status;

  Stream<SessionStatus> get statusStream;

  Future<void> restore();

  Future<void> signIn({required AuthTokens tokens});

  Future<void> signOut();

  void registerLogoutHook({required LogoutHook hook});
}
