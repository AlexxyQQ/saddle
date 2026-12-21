import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart'
    show
        AuthorizationRequestDetails,
        ClientAuthorizationTokensForScopesParameters,
        GoogleSignInPlatform;
import 'package:injectable/injectable.dart';

import '../../../../../core/error/app_exception.dart';
import '../../helpers/drive_failure_mapper.dart';
import 'drive_auth_data_source.dart';
import 'drive_client_config.dart';

@LazySingleton(as: IDriveAuthDataSource)
class GoogleDriveAuthDataSource implements IDriveAuthDataSource {
  GoogleDriveAuthDataSource({
    required GoogleSignIn signIn,
    required GoogleSignInPlatform platform,
    required DriveClientConfig config,
  }) : _signIn = signIn,
       _platform = platform,
       _config = config;

  static const List<String> scopes = [
    'https://www.googleapis.com/auth/drive.appdata',
  ];

  final GoogleSignIn _signIn;
  final GoogleSignInPlatform _platform;
  final DriveClientConfig _config;
  Future<void>? _initialized;
  GoogleSignInAccount? _account;

  @override
  bool get isConfigured => _config.configured;

  @override
  String? get email => _account?.email;

  @override
  Future<String?> restore() => _map(() async {
    await _initialize();
    if (!_config.silentSignIn) {
      return null;
    }
    final account = await _signIn.attemptLightweightAuthentication();
    if (account != null) {
      _account = account;
    }
    return account?.email;
  });

  @override
  Future<String> connect() => _map(() async {
    await _initialize();
    if (!_signIn.supportsAuthenticate()) {
      throw const PermissionException(debugMessage: 'authenticate');
    }
    final account = await _signIn.authenticate(scopeHint: scopes);
    _account = account;
    final client = account.authorizationClient;
    await client.authorizationForScopes(scopes) ??
        await client.authorizeScopes(scopes);
    return account.email;
  });

  @override
  Future<void> signOut() => _map(() async {
    await _initialize();
    _account = null;
    await _signIn.signOut();
  });

  @override
  Future<String> accessToken({
    required bool interactive,
    required String account,
  }) => _map(() async {
    await _initialize();
    final token =
        await _token(email: account, prompt: false) ??
        (interactive ? await _token(email: account, prompt: true) : null);
    if (token == null) {
      throw const UnauthorizedException(debugMessage: 'authorization');
    }
    return token;
  });

  @override
  Future<void> clearToken({required String token}) => _map(() async {
    await _initialize();
    await _signIn.authorizationClient.clearAuthorizationToken(
      accessToken: token,
    );
  });

  Future<void> _initialize() {
    if (!_config.configured) {
      throw const PermissionException(debugMessage: 'unconfigured');
    }
    return _initialized ??= _signIn
        .initialize(
          clientId: _config.clientId,
          serverClientId: _config.serverClientId,
        )
        .onError<Object>((error, stackTrace) {
          _initialized = null;
          Error.throwWithStackTrace(error, stackTrace);
        });
  }

  Future<String?> _token({required String email, required bool prompt}) async {
    if (_account == null && !_config.silentSignIn) {
      final tokens = await _platform.clientAuthorizationTokensForScopes(
        ClientAuthorizationTokensForScopesParameters(
          request: AuthorizationRequestDetails(
            scopes: scopes,
            userId: null,
            email: email,
            promptIfUnauthorized: prompt,
          ),
        ),
      );
      return tokens?.accessToken;
    }
    if (_account == null && prompt) {
      _account = await _signIn.authenticate(scopeHint: scopes);
    }
    final client = _account?.authorizationClient ?? _signIn.authorizationClient;
    return prompt
        ? (await client.authorizeScopes(scopes)).accessToken
        : (await client.authorizationForScopes(scopes))?.accessToken;
  }

  static bool _noCredential(GoogleSignInException error) =>
      error.description?.startsWith('No credential available') ?? false;

  static ValidationException _setup(GoogleSignInException error) =>
      ValidationException(
        statusCode: DriveFailureMapper.misconfigured,
        debugMessage: error.code.name,
        cause: error,
      );

  Future<T> _map<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on GoogleSignInException catch (error) {
      throw switch (error.code) {
        GoogleSignInExceptionCode.canceled ||
        GoogleSignInExceptionCode.interrupted => RequestCancelledException(
          debugMessage: error.code.name,
          cause: error,
        ),
        GoogleSignInExceptionCode.userMismatch => UnauthorizedException(
          debugMessage: error.code.name,
          cause: error,
        ),
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError => _setup(error),
        GoogleSignInExceptionCode.unknownError when _noCredential(error) =>
          _setup(error),
        _ => PermissionException(debugMessage: error.code.name, cause: error),
      };
    } on PlatformException catch (error) {
      throw PermissionException(debugMessage: error.code, cause: error);
    }
  }
}
