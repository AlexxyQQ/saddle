import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/features/vehicle_settings/data/helpers/drive_backup_codec.dart';
import 'package:saddle/features/vehicle_settings/data/helpers/drive_failure_mapper.dart';

void main() {
  test('encodes and decodes gzip backup payloads', () {
    const payload = '{"schema":6,"tables":{}}';
    final encoded = DriveBackupCodec.encode(contents: payload);

    expect(DriveBackupCodec.decode(bytes: encoded), payload);
  });

  test('rejects gzip payload expanding past maxBytes', () {
    final raw = Uint8List(DriveBackupCodec.maxBytes + 1024);
    final bomb = gzip.encode(raw);

    expect(bomb.length, lessThan(DriveBackupCodec.maxBytes));
    expect(
      () => DriveBackupCodec.decode(bytes: bomb),
      throwsA(
        isA<ValidationException>().having(
          (error) => error.statusCode,
          'statusCode',
          DriveFailureMapper.tooLarge,
        ),
      ),
    );
  });
}
