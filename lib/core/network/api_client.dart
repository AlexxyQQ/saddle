import 'package:dio/dio.dart';

typedef JsonDecoder<T> = T Function(Object? json);

abstract interface class IApiClient {
  Future<T> get<T>(
    String path, {
    required JsonDecoder<T> decode,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  });

  Future<T> post<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  });

  Future<T> put<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  });

  Future<T> patch<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  });

  Future<T> delete<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? query,
    Map<String, String>? headers,
    bool skipAuth = false,
    CancelToken? cancelToken,
  });
}

abstract final class Decoders {
  static Map<String, dynamic> object(Object? json) =>
      json as Map<String, dynamic>;

  static List<T> list<T>(
    Object? json, {
    required T Function(Map<String, dynamic>) fromJson,
  }) => (json as List<dynamic>)
      .map((item) => fromJson(item as Map<String, dynamic>))
      .toList();

  static void ignore(Object? _) {}
}
