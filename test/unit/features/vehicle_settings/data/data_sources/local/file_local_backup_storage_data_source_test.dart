import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/local/file_local_backup_storage_data_source.dart';

void main() {
  late Directory tempDir;
  late List<({String path, String mimeType})> exported;
  late FileLocalBackupStorageDataSource storage;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('saddle_local_backup_');
    exported = [];
    storage = FileLocalBackupStorageDataSource(
      directoryProvider: () async => tempDir,
      exporter: ({required path, required mimeType}) async {
        exported.add((path: path, mimeType: mimeType));
      },
    );
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'saves atomically, lists newest first, and prunes beyond keep',
    () async {
      for (var i = 0; i < 7; i++) {
        await storage.save(
          bytes: Uint8List.fromList([i, i + 1]),
          at: DateTime.utc(2026, 7, 1, 9, 0, i),
          keep: 5,
        );
      }

      final files = await storage.list();

      expect(files, hasLength(5));
      expect(files.first.createdAt.toUtc().second, 6);
      expect(files.last.createdAt.toUtc().second, 2);
      expect(await storage.read(path: files.first.path), [6, 7]);
    },
  );

  test('returns null for latest when no backups exist', () async {
    expect(await storage.latest(), isNull);
  });

  test('throws NotFoundException when reading a missing path', () async {
    await expectLater(
      storage.read(path: '${tempDir.path}/missing.json.gz'),
      throwsA(isA<NotFoundException>()),
    );
  });

  test('exports the saved file path with gzip content type', () async {
    final saved = await storage.save(
      bytes: Uint8List.fromList([1, 2, 3]),
      at: DateTime.utc(2026, 7, 1, 9),
      keep: 5,
    );

    await storage.exportFile(path: saved.path);

    expect(exported, hasLength(1));
    expect(exported.single.path, saved.path);
    expect(exported.single.mimeType, 'application/gzip');
  });
}
