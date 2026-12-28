import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/error/app_exception.dart';
import '../../../../../core/network/dio_exception_mapper.dart';
import '../../helpers/drive_backup_codec.dart';
import '../../helpers/drive_failure_mapper.dart';
import '../../models/drive_backup_file_model.dart';

@lazySingleton
class DriveFilesDataSource {
  DriveFilesDataSource({@Named('driveBackupDio') required Dio dio})
    : _dio = dio;

  static const String host = 'www.googleapis.com';
  static const String filesPath = '/drive/v3/files';
  static const String uploadPath = '/upload/drive/v3/files';
  static const int chunkBytes = 16 * 256 * 1024;
  static const int maxStalls = 3;
  static const String _json = 'application/json; charset=UTF-8';

  final Dio _dio;

  Future<List<DriveBackupFileModel>> list({
    required String token,
    required List<String> names,
  }) => _map(() async {
    final query = names.map((name) => "name = '$name'").join(' or ');
    final response = await _dio.get<Map<String, dynamic>>(
      filesPath,
      queryParameters: {
        'spaces': 'appDataFolder',
        'q': '($query) and trashed = false',
        'orderBy': 'createdTime desc',
        'fields': 'files(id,name,size,createdTime)',
        'pageSize': 100,
      },
      options: Options(headers: _headers(token: token)),
    );
    final files = response.data?['files'];
    if (files is! List<dynamic>) {
      throw const ParseException(debugMessage: 'files');
    }
    try {
      return [
        for (final file in files)
          DriveBackupFileModel.fromJson(file as Map<String, dynamic>),
      ];
    } on Object catch (error) {
      throw ParseException(debugMessage: 'file', cause: error);
    }
  });

  Future<DriveBackupFileModel> upload({
    required String token,
    required String name,
    required String contentType,
    required Uint8List bytes,
  }) => _map(() async {
    final session = await _dio.post<void>(
      uploadPath,
      queryParameters: {'uploadType': 'resumable', 'fields': 'id'},
      data: {
        'name': name,
        'mimeType': contentType,
        'parents': ['appDataFolder'],
      },
      options: Options(
        headers: {
          ..._headers(token: token),
          'X-Upload-Content-Type': contentType,
          'X-Upload-Content-Length': bytes.length,
        },
        contentType: _json,
      ),
    );
    final target = _sessionUri(location: session.headers.value('location'));
    var offset = 0;
    var stalls = 0;
    while (true) {
      final end = math.min(offset + chunkBytes, bytes.length);
      final response = await _dio.putUri<Map<String, dynamic>>(
        target,
        data: Stream<List<int>>.value(bytes.sublist(offset, end)),
        options: Options(
          headers: {
            ..._headers(token: token),
            Headers.contentLengthHeader: end - offset,
            'Content-Range': 'bytes $offset-${end - 1}/${bytes.length}',
          },
          contentType: contentType,
          validateStatus: (status) =>
              status == 200 || status == 201 || status == 308,
        ),
      );
      if (response.statusCode != 308) {
        final id = response.data?['id'];
        if (id is! String) {
          throw const ParseException(debugMessage: 'upload id');
        }
        return DriveBackupFileModel(id: id, name: name);
      }
      final next = _nextOffset(
        range: response.headers.value('range'),
        length: bytes.length,
      );
      stalls = next > offset ? 0 : stalls + 1;
      if (stalls >= maxStalls) {
        throw const NetworkException(debugMessage: 'upload stalled');
      }
      offset = next;
    }
  });

  Future<Uint8List> download({
    required String token,
    required String id,
  }) => _map(() async {
    final response = await _dio.get<ResponseBody>(
      '$filesPath/${Uri.encodeComponent(id)}',
      queryParameters: {'alt': 'media'},
      options: Options(
        headers: _headers(token: token),
        responseType: ResponseType.stream,
      ),
    );
    final contentLength = int.tryParse(
      response.headers.value(Headers.contentLengthHeader) ?? '',
    );
    if (contentLength != null && contentLength > DriveBackupCodec.maxBytes) {
      await response.data?.stream.listen(null).cancel();
      throw const ValidationException(statusCode: DriveFailureMapper.tooLarge);
    }
    final body = response.data;
    if (body == null) {
      throw const ParseException(debugMessage: 'download');
    }
    final builder = BytesBuilder(copy: false);
    await for (final chunk in body.stream) {
      builder.add(chunk);
      if (builder.length > DriveBackupCodec.maxBytes) {
        throw const ValidationException(
          statusCode: DriveFailureMapper.tooLarge,
        );
      }
    }
    if (builder.isEmpty) {
      throw const ParseException(debugMessage: 'download');
    }
    return builder.takeBytes();
  });

  Future<void> delete({required String token, required String id}) =>
      _map(() async {
        await _dio.delete<void>(
          '$filesPath/${Uri.encodeComponent(id)}',
          options: Options(headers: _headers(token: token)),
        );
      });

  Map<String, Object> _headers({required String token}) => {
    'Authorization': 'Bearer $token',
  };

  Uri _sessionUri({required String? location}) {
    final uri = location == null ? null : Uri.tryParse(location);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != host ||
        (uri.hasPort && uri.port != 443) ||
        uri.userInfo.isNotEmpty ||
        uri.path != uploadPath) {
      throw const ParseException(debugMessage: 'upload session');
    }
    return uri;
  }

  int _nextOffset({required String? range, required int length}) {
    if (range == null) {
      return 0;
    }
    final match = RegExp(r'^bytes=0-(\d+)$').firstMatch(range.trim());
    final last = match == null ? null : int.tryParse(match.group(1)!);
    if (last == null || last < 0 || last >= length) {
      throw const ParseException(debugMessage: 'upload range');
    }
    return last + 1;
  }

  Future<T> _map<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (error) {
      final reason = _reason(body: error.response?.data);
      if (const {'storageQuotaExceeded', 'quotaExceeded'}.contains(reason)) {
        throw ServerException(
          statusCode: DriveFailureMapper.storageFull,
          debugMessage: reason,
          cause: error,
        );
      }
      if (const {
        'rateLimitExceeded',
        'userRateLimitExceeded',
      }.contains(reason)) {
        throw ServerException(
          statusCode: DriveFailureMapper.rateLimited,
          debugMessage: reason,
          cause: error,
        );
      }
      throw mapDioException(exception: error);
    }
  }

  String? _reason({required Object? body}) {
    if (body is! Map<String, dynamic>) {
      return null;
    }
    final error = body['error'];
    if (error is! Map<String, dynamic>) {
      return null;
    }
    final errors = error['errors'];
    if (errors is! List<dynamic> || errors.isEmpty) {
      return null;
    }
    final first = errors.first;
    return first is Map<String, dynamic> && first['reason'] is String
        ? first['reason'] as String
        : null;
  }
}
