import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../../../../core/error/app_exception.dart';

abstract final class DriveBackupCodec {
  static const String fileName = 'saddle-backup.json.gz';
  static const String legacyFileName = 'saddle-backup.json';
  static const List<String> fileNames = [fileName, legacyFileName];
  static const String contentType = 'application/gzip';
  static const int maxBytes = 64 * 1024 * 1024;

  static Uint8List encode({required String contents}) =>
      Uint8List.fromList(gzip.encode(utf8.encode(contents)));

  static String decode({required List<int> bytes}) {
    try {
      final compressed =
          bytes.length > 1 && bytes[0] == 0x1f && bytes[1] == 0x8b;
      return utf8.decode(compressed ? gzip.decode(bytes) : bytes);
    } on FormatException catch (error) {
      throw ParseException(debugMessage: 'backup encoding', cause: error);
    }
  }

  static Future<String> fingerprint({required String contents}) async {
    final hash = await Sha256().hash(utf8.encode(contents));
    return base64Url.encode(hash.bytes);
  }
}
