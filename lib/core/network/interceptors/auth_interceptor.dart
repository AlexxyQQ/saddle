import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../services/logger/data/app_logger.dart';
import '../../session/session.dart';
import '../../session/session_authority.dart';
import '../network_constants.dart';

@lazySingleton
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required ISessionAuthority authority,
    required ITokenStore tokenStore,
    @Named(NetworkNames.apiBaseUrl) required String baseUrl,
  }) : _authority = authority,
       _tokenStore = tokenStore,
       _hostMatcher = ApiHostMatcher(baseUrl: baseUrl);

  final ISessionAuthority _authority;
  final ITokenStore _tokenStore;
  final ApiHostMatcher _hostMatcher;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.extra.remove(RequestExtras.sessionGeneration);
    final wantsToken =
        options.extra[RequestExtras.skipAuth] != true &&
        _hostMatcher.matches(options.uri) &&
        !AuthHeader.isPresent(headers: options.headers);
    if (wantsToken) {
      await _attachToken(options);
    }
    handler.next(options);
  }

  Future<void> _attachToken(RequestOptions options) async {
    final generation = _authority.generation;
    final signingOut = _authority.isSigningOut;
    final AuthTokens? tokens;
    try {
      tokens = await _tokenStore.read();
    } catch (e, s) {
      AppLogger.warning(
        'Could not read tokens; sending request without Authorization',
        error: e,
        stackTrace: s,
        name: 'AuthInterceptor',
      );
      return;
    }
    if (tokens == null ||
        tokens.accessToken.isEmpty ||
        generation != _authority.generation) {
      return;
    }
    if (!signingOut && !_authority.isSigningOut) {
      options.extra[RequestExtras.sessionGeneration] = generation;
    }
    options.headers[AuthHeader.name] = AuthHeader.bearer(
      token: tokens.accessToken,
    );
  }
}
