import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../config/constants/api/api_constants.dart';
import '../../config/env/app_env.dart';
import 'dev_http_adapter.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/logging_interceptor.dart';
import 'interceptors/refresh_token_interceptor.dart';
import 'network_constants.dart';

@module
abstract class NetworkModule {
  @Named(NetworkNames.apiBaseUrl)
  String get apiBaseUrl => AppEnv.normalizeBaseUrl(url: AppEnv.baseUrl);

  @Named(NetworkNames.refreshDio)
  @lazySingleton
  Dio refreshDio(@Named(NetworkNames.apiBaseUrl) String baseUrl) =>
      buildBaseDio(
        baseUrl: baseUrl,
        interceptors: [if (kDebugMode) LoggingInterceptor()],
      );

  @lazySingleton
  Dio dio(
    @Named(NetworkNames.apiBaseUrl) String baseUrl,
    AuthInterceptor authInterceptor,
    RefreshTokenInterceptor refreshTokenInterceptor,
  ) => buildBaseDio(
    baseUrl: baseUrl,
    interceptors: [
      authInterceptor,
      refreshTokenInterceptor,
      if (kDebugMode) LoggingInterceptor(),
    ],
  );
}

Dio buildBaseDio({
  required String baseUrl,
  List<Interceptor> interceptors = const [],
}) {
  final normalizedBaseUrl = AppEnv.normalizeBaseUrl(url: baseUrl);
  final dio = Dio(
    BaseOptions(
      baseUrl: normalizedBaseUrl,
      connectTimeout: ApiConstants.connectTimeout,
      sendTimeout: ApiConstants.sendTimeout,
      receiveTimeout: ApiConstants.receiveTimeout,
      headers: Map.of(ApiConstants.defaultHeaders),
    ),
  );
  final devAdapter = createDevHttpClientAdapter(baseUrl: normalizedBaseUrl);
  if (devAdapter != null) {
    dio.httpClientAdapter = devAdapter;
  }
  dio.interceptors.addAll(interceptors);
  return dio;
}
