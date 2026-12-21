import 'dart:io';

import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../../core/error/app_exception.dart';
import 'ride_export_data_source.dart';

@LazySingleton(as: IRideExportDataSource)
class ShareRideExportDataSource implements IRideExportDataSource {
  const ShareRideExportDataSource();

  @override
  Future<void> share({required String csv, required String fileName}) async {
    try {
      final folder = await getTemporaryDirectory();
      final file = File('${folder.path}/$fileName');
      await file.writeAsString(csv, flush: true);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path, mimeType: 'text/csv')]),
      );
    } on Object catch (error) {
      throw StorageException(cause: error);
    }
  }
}
