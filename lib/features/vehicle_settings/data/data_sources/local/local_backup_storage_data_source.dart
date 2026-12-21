import 'dart:typed_data';

import '../../models/local_backup_file_model.dart';

abstract interface class ILocalBackupStorageDataSource {
  Future<LocalBackupFileModel> save({
    required Uint8List bytes,
    required DateTime at,
    required int keep,
  });

  Future<List<LocalBackupFileModel>> list();

  Future<LocalBackupFileModel?> latest();

  Future<Uint8List> read({required String path});

  Future<void> exportFile({required String path});
}
