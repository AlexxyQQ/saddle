import 'dart:async';

import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../error/app_exception.dart';
import '../../services/logger/data/app_logger.dart';
import '../../session/session.dart';
import '../../session/session_authority.dart';
import '../network_constants.dart';
import '../token_refresher.dart';

@lazySingleton
class RefreshTokenInterceptor extends Interceptor {
  RefreshTokenInterceptor({
    required ITokenStore tokenStore,
    required ISessionAuthority authority,
    required ITokenRefresher refresher,
    @Named(NetworkNames.refreshDio) required Dio retryDio,
  }) : _tokenStore = tokenStore,
       _authority = authority,
       _refresher = refresher,
       _retryDio = retryDio;

  final ITokenStore _tokenStore;
  final ISessionAuthority _authority;
  final ITokenRefresher _refresher;
  final Dio _retryDio;
  final Map<({int generation, String? accessToken}), Future<AuthTokens?>>
  _inFlightRefreshes = {};

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final generation = _refreshableGeneration(err);
    if (generation == null || options.data is Stream<dynamic>) {
      handler.next(err);
      return;
    }

    try {
      final tokens = await _freshTokensFor(
        options: options,
        generation: generation,
      );
      if (tokens == null) {
        handler.next(err);
        return;
      }
      final data = options.data;
      final retryOptions = options.copyWith(
        data: data is FormData ? data.clone() : data,
        headers: AuthHeader.withBearer(
          headers: options.headers,
          token: tokens.accessToken,
        ),
        extra: {...options.extra, RequestExtras.retried: true},
      );
      handler.resolve(await _retryDio.fetch<Object?>(retryOptions));
    } on DioException catch (e) {
      handler.reject(e);
    } catch (error) {
      handler.reject(DioException(requestOptions: options, error: error));
    }
  }

  int? _refreshableGeneration(DioException err) {
    final extra = err.requestOptions.extra;
    final generation = extra[RequestExtras.sessionGeneration];
    final handled =
        err.response?.statusCode == 401 &&
        generation is int &&
        generation == _authority.generation &&
        !_authority.isSigningOut &&
        extra[RequestExtras.retried] != true &&
        extra[RequestExtras.isRefreshRequest] != true;
    return handled ? generation : null;
  }

  Future<AuthTokens?> _freshTokensFor({
    required RequestOptions options,
    required int generation,
  }) async {
    final current = await _tokenStore.read();
    if (current == null ||
        generation != _authority.generation ||
        _authority.isSigningOut) {
      return null;
    }
    final sentToken = AuthHeader.tokenOf(headers: options.headers);
    if (sentToken != current.accessToken) {
      return current;
    }
    final key = (generation: generation, accessToken: sentToken);
    final existing = _inFlightRefreshes[key];
    if (existing != null) {
      return existing;
    }
    late final Future<AuthTokens?> flight;
    flight = _refresh(current: current, generation: generation).whenComplete(
      () {
        if (identical(_inFlightRefreshes[key], flight)) {
          unawaited(_inFlightRefreshes.remove(key));
        }
      },
    );
    return _inFlightRefreshes[key] = flight;
  }

  Future<AuthTokens?> _refresh({
    required AuthTokens current,
    required int generation,
  }) async {
    final AuthTokens refreshed;
    try {
      final refreshToken = current.refreshToken;
      if (refreshToken == null) {
        throw const UnauthorizedException();
      }
      refreshed = await _refresher.refresh(refreshToken: refreshToken);
    } on AppException catch (e) {
      if (_isTerminalAuthError(e)) {
        await _safeExpire(generation: generation);
      }
      rethrow;
    }
    final saved = await _authority.saveRefreshedTokens(
      generation: generation,
      tokens: refreshed,
    );
    return saved ? refreshed : null;
  }

  static bool _isTerminalAuthError(AppException error) =>
      error is UnauthorizedException ||
      error is ForbiddenException ||
      (error is ValidationException && error.statusCode == 400);

  Future<void> _safeExpire({required int generation}) async {
    try {
      await _authority.expire(generation: generation);
    } catch (e, s) {
      AppLogger.warning(
        'Failed to expire session after terminal refresh error',
        error: e,
        stackTrace: s,
        name: 'RefreshTokenInterceptor',
      );
    }
  }
}
