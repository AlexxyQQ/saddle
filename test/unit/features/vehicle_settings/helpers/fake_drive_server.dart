import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/remote/drive_files_data_source.dart';

class FakeDriveServer implements HttpClientAdapter {
  final Map<String, ({String name, DateTime created, Uint8List bytes})> files =
      {};
  final List<RequestOptions> requests = [];
  final Set<String> rejectedTokens = {};
  final List<String> ranges = [];
  Map<String, Object?>? failure;
  int failureStatus = 500;
  bool offline = false;
  int _next = 0;
  String _name = '';
  final BytesBuilder _upload = BytesBuilder();

  Dio get dio => Dio(
    BaseOptions(
      baseUrl: 'https://${DriveFilesDataSource.host}',
      followRedirects: false,
    ),
  )..httpClientAdapter = this;

  String add({
    required Uint8List bytes,
    required DateTime created,
    String name = 'saddle-backup.json.gz',
  }) {
    final id = 'file${_next++}';
    files[id] = (name: name, created: created, bytes: bytes);
    return id;
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final body = <int>[
      if (requestStream != null)
        await for (final chunk in requestStream) ...chunk,
    ];
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    final token = '${options.headers['Authorization']}'.split(' ').last;
    if (rejectedTokens.contains(token)) {
      return _json(status: 401, body: const <String, Object?>{});
    }
    if (failure case final error?) {
      return _json(status: failureStatus, body: error);
    }
    final path = options.uri.path;
    switch (options.method) {
      case 'POST':
        _name =
            (jsonDecode(utf8.decode(body)) as Map<String, dynamic>)['name']
                as String;
        _upload.clear();
        return ResponseBody.fromString(
          '',
          200,
          headers: {
            'location': [
              'https://${DriveFilesDataSource.host}'
                  '${DriveFilesDataSource.uploadPath}?upload_id=1',
            ],
          },
        );
      case 'PUT':
        final range = '${options.headers['Content-Range']}';
        ranges.add(range);
        _upload.add(body);
        final total = int.parse(range.split('/').last);
        if (_upload.length < total) {
          return ResponseBody.fromString(
            '',
            308,
            headers: {
              'range': ['bytes=0-${_upload.length - 1}'],
            },
          );
        }
        final id = add(
          name: _name,
          bytes: _upload.toBytes(),
          created: DateTime.utc(2026, 6).add(Duration(minutes: _next)),
        );
        return _json(status: 200, body: {'id': id});
      case 'DELETE':
        files.remove(path.split('/').last);
        return ResponseBody.fromString('', 204);
      case 'GET' when path == DriveFilesDataSource.filesPath:
        final sorted = files.entries.toList()
          ..sort((a, b) => b.value.created.compareTo(a.value.created));
        return _json(
          status: 200,
          body: {
            'files': [
              for (final file in sorted)
                {
                  'id': file.key,
                  'name': file.value.name,
                  'size': '${file.value.bytes.length}',
                  'createdTime': file.value.created.toIso8601String(),
                },
            ],
          },
        );
      case _:
        return ResponseBody.fromBytes(files[path.split('/').last]!.bytes, 200);
    }
  }

  @override
  void close({bool force = false}) {}

  ResponseBody _json({required int status, required Object body}) =>
      ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
}
