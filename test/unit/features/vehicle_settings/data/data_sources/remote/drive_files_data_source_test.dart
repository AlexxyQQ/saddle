import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/remote/drive_files_data_source.dart';

import '../../../helpers/fake_drive_server.dart';

void main() {
  test('uploads a large file in resumable chunks', () async {
    final server = FakeDriveServer();
    const chunk = DriveFilesDataSource.chunkBytes;
    final bytes = Uint8List.fromList(
      List.generate(chunk * 2 + 10, (index) => index % 251),
    );

    await DriveFilesDataSource(dio: server.dio).upload(
      token: 'token',
      name: 'backup',
      contentType: 'application/gzip',
      bytes: bytes,
    );

    expect(server.ranges, [
      'bytes 0-${chunk - 1}/${bytes.length}',
      'bytes $chunk-${chunk * 2 - 1}/${bytes.length}',
      'bytes ${chunk * 2}-${bytes.length - 1}/${bytes.length}',
    ]);
    expect(server.files.values.single.bytes, bytes);
  });
}
