import 'dart:io';

import 'package:path_provider/path_provider.dart';

abstract final class RideMapCache {
  static const String folderName = '.vector_map';
  static const String probeName = 'writable';

  static Future<void> ensureWritable() async {
    final root = await getTemporaryDirectory();
    final folder = Directory('${root.path}/$folderName');
    await folder.create(recursive: true);
    await File(
      '${folder.path}/$probeName',
    ).writeAsString(probeName, flush: true);
  }
}
