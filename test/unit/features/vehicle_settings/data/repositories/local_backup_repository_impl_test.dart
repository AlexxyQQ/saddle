import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/config/constants/gen/locale_keys.g.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_ride_activity_store.dart';
import 'package:saddle/core/services/vehicle/domain/entities/ride_activity.dart';
import 'package:saddle/core/services/vehicle/domain/garage_store.dart';
import 'package:saddle/core/storage/database/app_database.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/local/file_local_backup_storage_data_source.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/local/local_backup_preferences.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/local/local_backup_snapshot.dart';
import 'package:saddle/features/vehicle_settings/data/repositories/local_backup_repository_impl.dart';
import 'package:saddle/features/vehicle_settings/domain/enums/local_backup_trigger.dart';

import '../../../../../helpers/in_memory_preferences_store.dart';

class _Garage extends Mock implements IGarageStore {}

void main() {
  late AppDatabase database;
  late Directory tempDir;
  late List<String> exportedPaths;
  late InMemoryPreferencesStore store;
  late InMemoryRideActivityStore activity;
  late _Garage garage;
  late LocalBackupRepositoryImpl repository;
  late DateTime now;

  LocalBackupRepositoryImpl build() => LocalBackupRepositoryImpl(
    snapshot: LocalBackupSnapshot(database: database, preferences: store),
    storage: FileLocalBackupStorageDataSource(
      directoryProvider: () async => tempDir,
      exporter: ({required path, required mimeType}) async {
        exportedPaths.add(path);
      },
    ),
    preferences: LocalBackupPreferences(preferences: store),
    activity: activity,
    garage: garage,
    clock: () => now,
  );

  Future<void> addRide({required int id}) => database.customStatement(
    'INSERT INTO rides (id, start, end_t) VALUES ($id, 1, 2)',
  );

  Future<List<int>> rideIds() async => [
    for (final ride in await database.select(database.ridesTable).get())
      ride.id,
  ];

  setUp(() async {
    database = AppDatabase(executor: NativeDatabase.memory());
    tempDir = await Directory.systemTemp.createTemp('saddle_local_repo_');
    exportedPaths = [];
    store = InMemoryPreferencesStore();
    activity = InMemoryRideActivityStore();
    garage = _Garage();
    now = DateTime.utc(2026, 7, 1, 9);
    when(garage.load).thenAnswer((_) async {});
    repository = build();
  });

  tearDown(() async {
    await database.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('saves locally and restores all rides and preferences', () async {
    await addRide(id: 11);
    await store.setString(key: 'prefs.locale', value: 'ne-NP');

    final saved = await repository.backup(trigger: LocalBackupTrigger.manual);
    expect(saved.isRight(), isTrue);
    expect(repository.status.backupCount, 1);

    await database.customStatement('DELETE FROM rides');
    await addRide(id: 99);
    await store.setString(key: 'prefs.locale', value: 'en-GB');

    final restored = await repository.restore();
    expect(restored.isRight(), isTrue);
    expect(await rideIds(), [11]);
    expect(store.getString(key: 'prefs.locale'), 'ne-NP');
    verify(garage.load).called(1);
  });

  test(
    'skips automatic backup when snapshot fingerprint is unchanged',
    () async {
      await addRide(id: 1);

      await repository.backup(trigger: LocalBackupTrigger.automatic);
      now = now.add(const Duration(minutes: 5));
      await repository.backup(trigger: LocalBackupTrigger.automatic);

      expect(repository.status.backupCount, 1);
    },
  );

  test('exportFile saves a local backup and invokes exporter', () async {
    await addRide(id: 5);

    final result = await repository.exportFile();

    expect(result.isRight(), isTrue);
    expect(exportedPaths, hasLength(1));
    expect(File(exportedPaths.single).existsSync(), isTrue);
    expect(repository.status.backupCount, 1);
  });

  test('refuses restore while a ride is recording', () async {
    await addRide(id: 5);
    await repository.backup(trigger: LocalBackupTrigger.manual);
    activity.update(activity: const RideActivity(recording: true));

    final result = await repository.restore();

    final failure = result.getLeft().toNullable();
    expect(failure?.type, FailureType.validation);
    expect(
      failure?.messageKey,
      LocaleKeys.features_localBackup_errors_recording,
    );
  });

  test('returns empty error when nothing exists to back up', () async {
    final result = await repository.backup(trigger: LocalBackupTrigger.manual);

    final failure = result.getLeft().toNullable();
    expect(failure?.type, FailureType.cache);
    expect(failure?.messageKey, LocaleKeys.features_localBackup_errors_empty);
  });

  test('persists auto backup preference across restarts', () async {
    expect(repository.status.autoBackup, isTrue);

    await repository.setAutoBackup(enabled: false);
    final restarted = build();

    expect(restarted.status.autoBackup, isFalse);
  });
}
