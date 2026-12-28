import 'dart:io';
import 'dart:typed_data';

import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../../core/error/app_exception.dart';
import '../../helpers/drive_backup_codec.dart';
import '../../models/local_backup_file_model.dart';
import 'local_backup_storage_data_source.dart';

@LazySingleton(as: ILocalBackupStorageDataSource)
class FileLocalBackupStorageDataSource
    implements ILocalBackupStorageDataSource {
  const FileLocalBackupStorageDataSource({
    @ignoreParam Future<Directory> Function()? directoryProvider,
    @ignoreParam
    Future<void> Function({required String path, required String mimeType})?
    exporter,
  }) : _directoryProvider = directoryProvider,
       _exporter = exporter;

  static const String folderName = 'saddle_backups';
  static const String filePrefix = 'saddle-backup-';
  static const String fileExtension = '.json.gz';

  final Future<Directory> Function()? _directoryProvider;
  final Future<void> Function({required String path, required String mimeType})?
  _exporter;

  @override
  Future<LocalBackupFileModel> save({
    required Uint8List bytes,
    required DateTime at,
    required int keep,
  }) async {
    File? tempFile;
    try {
      final folder = await _backupDirectory();
      final name = _fileName(at: at);
      final targetPath = '${folder.path}${Platform.pathSeparator}$name';
      tempFile = File('$targetPath.tmp');
      await tempFile.writeAsBytes(bytes, flush: true);
      final savedFile = await tempFile.rename(targetPath);
      tempFile = null;
      await _prune(folder: folder, keep: keep);
      return LocalBackupFileModel(
        path: savedFile.path,
        fileName: name,
        bytes: bytes.length,
        createdAt: at,
      );
    } on AppException {
      await _deleteQuietly(file: tempFile);
      rethrow;
    } on Object catch (error) {
      await _deleteQuietly(file: tempFile);
      throw StorageException(cause: error);
    }
  }

  @override
  Future<List<LocalBackupFileModel>> list() async {
    try {
      final folder = await _backupDirectory();
      final files = <LocalBackupFileModel>[];
      await for (final entity in folder.list()) {
        if (entity is! File) {
          continue;
        }
        final name = _baseName(path: entity.path);
        if (!name.startsWith(filePrefix) || !name.endsWith(fileExtension)) {
          continue;
        }
        final stat = entity.statSync();
        files.add(
          LocalBackupFileModel(
            path: entity.path,
            fileName: name,
            bytes: stat.size,
            createdAt: _parseTimestamp(fileName: name) ?? stat.modified,
          ),
        );
      }
      files.sort((a, b) {
        final byTime = b.createdAt.compareTo(a.createdAt);
        return byTime != 0 ? byTime : b.fileName.compareTo(a.fileName);
      });
      return files;
    } on AppException {
      rethrow;
    } on Object catch (error) {
      throw StorageException(cause: error);
    }
  }

  @override
  Future<LocalBackupFileModel?> latest() async {
    final files = await list();
    return files.isEmpty ? null : files.first;
  }

  @override
  Future<Uint8List> read({required String path}) async {
    try {
      final file = File(path);
      if (!file.existsSync()) {
        throw const NotFoundException(debugMessage: 'local backup missing');
      }
      return await file.readAsBytes();
    } on AppException {
      rethrow;
    } on Object catch (error) {
      throw StorageException(cause: error);
    }
  }

  @override
  Future<void> exportFile({required String path}) async {
    try {
      final exporter = _exporter;
      if (exporter != null) {
        await exporter(path: path, mimeType: DriveBackupCodec.contentType);
        return;
      }
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(path, mimeType: DriveBackupCodec.contentType)],
        ),
      );
    } on AppException {
      rethrow;
    } on Object catch (error) {
      throw StorageException(cause: error);
    }
  }

  Future<Directory> _backupDirectory() async {
    final root = _directoryProvider != null
        ? await _directoryProvider()
        : await getApplicationDocumentsDirectory();
    final folder = Directory(
      '${root.path}${Platform.pathSeparator}$folderName',
    );
    if (!folder.existsSync()) {
      await folder.create(recursive: true);
    }
    return folder;
  }

  Future<void> _prune({required Directory folder, required int keep}) async {
    final files = await list();
    for (final file in files.skip(keep)) {
      final handle = File(file.path);
      if (handle.existsSync()) {
        await handle.delete();
      }
    }
  }

  Future<void> _deleteQuietly({required File? file}) async {
    if (file == null) {
      return;
    }
    try {
      if (file.existsSync()) {
        await file.delete();
      }
    } on Object {
      return;
    }
  }

  String _fileName({required DateTime at}) {
    final utc = at.toUtc();
    final year = utc.year.toString().padLeft(4, '0');
    final month = utc.month.toString().padLeft(2, '0');
    final day = utc.day.toString().padLeft(2, '0');
    final hour = utc.hour.toString().padLeft(2, '0');
    final minute = utc.minute.toString().padLeft(2, '0');
    final second = utc.second.toString().padLeft(2, '0');
    final ms = utc.millisecond.toString().padLeft(3, '0');
    return '$filePrefix$year$month$day-$hour$minute$second-$ms$fileExtension';
  }

  DateTime? _parseTimestamp({required String fileName}) {
    final body = fileName.substring(
      filePrefix.length,
      fileName.length - fileExtension.length,
    );
    final parts = body.split('-');
    if (parts.length != 3 ||
        parts[0].length != 8 ||
        parts[1].length != 6 ||
        parts[2].length != 3) {
      return null;
    }
    final year = int.tryParse(parts[0].substring(0, 4));
    final month = int.tryParse(parts[0].substring(4, 6));
    final day = int.tryParse(parts[0].substring(6, 8));
    final hour = int.tryParse(parts[1].substring(0, 2));
    final minute = int.tryParse(parts[1].substring(2, 4));
    final second = int.tryParse(parts[1].substring(4, 6));
    final ms = int.tryParse(parts[2]);
    if (year == null ||
        month == null ||
        day == null ||
        hour == null ||
        minute == null ||
        second == null ||
        ms == null) {
      return null;
    }
    final parsed = DateTime.utc(year, month, day, hour, minute, second, ms);
    if (parsed.year != year ||
        parsed.month != month ||
        parsed.day != day ||
        parsed.hour != hour ||
        parsed.minute != minute ||
        parsed.second != second ||
        parsed.millisecond != ms) {
      return null;
    }
    return parsed.toLocal();
  }

  String _baseName({required String path}) {
    final slash = path.lastIndexOf(RegExp(r'[/\\]'));
    return slash < 0 ? path : path.substring(slash + 1);
  }
}
