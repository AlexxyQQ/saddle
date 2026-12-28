import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../error/app_exception.dart';
import 'api_client.dart';
import 'dio_exception_mapper.dart';
import 'network_constants.dart';

@LazySingleton(as: IApiClient)
class DioApiClient implements IApiClient {
  DioApiClient({required Dio dio}) : _dio = dio;

  final Dio _dio;

  @override
  Future<T> get<T>(
    String path, {
    required JsonDecoder<T> decode,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  }) => _request(
    'GET',
    path,
    decode,
    query: query,
    headers: headers,
    skipAuth: skipAuth,
    cancelToken: cancelToken,
  );

  @override
  Future<T> post<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  }) => _request(
    'POST',
    path,
    decode,
    body: body,
    query: query,
    headers: headers,
    skipAuth: skipAuth,
    cancelToken: cancelToken,
  );

  @override
  Future<T> put<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  }) => _request(
    'PUT',
    path,
    decode,
    body: body,
    query: query,
    headers: headers,
    skipAuth: skipAuth,
    cancelToken: cancelToken,
  );

  @override
  Future<T> patch<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  }) => _request(
    'PATCH',
    path,
    decode,
    body: body,
    query: query,
    headers: headers,
    skipAuth: skipAuth,
    cancelToken: cancelToken,
  );

  @override
  Future<T> delete<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  }) => _request(
    'DELETE',
    path,
    decode,
    body: body,
    query: query,
    headers: headers,
    skipAuth: skipAuth,
    cancelToken: cancelToken,
  );

  Future<T> _request<T>(
    String method,
    String path,
    JsonDecoder<T> decode, {
    Object? body,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  }) async {
    final Response<Object?> response;
    try {
      response = await _dio.request<Object?>(
        path,
        data: body,
        queryParameters: query,
        cancelToken: cancelToken,
        options: Options(
          method: method,
          headers: headers,
          extra: skipAuth ? const {RequestExtras.skipAuth: true} : null,
        ),
      );
    } on DioException catch (e) {
      throw mapDioException(exception: e);
    }

    try {
      final data = response.data;
      return decode(data);
    } on AppException {
      rethrow;
    } catch (e, s) {
      Error.throwWithStackTrace(
        ParseException(
          debugMessage: 'Failed to decode $method $path (${e.runtimeType})',
          cause: e,
        ),
        s,
      );
    }
  }
}
