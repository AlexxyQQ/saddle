import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/config/constants/gen/locale_keys.g.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_ride_activity_store.dart';
import 'package:saddle/core/services/vehicle/domain/entities/ride_activity.dart';
import 'package:saddle/core/services/vehicle/domain/garage_store.dart';
import 'package:saddle/core/storage/database/app_database.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/local/drive_backup_preferences.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/local/drive_backup_snapshot.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/remote/drive_files_data_source.dart';
import 'package:saddle/features/vehicle_settings/data/repositories/drive_backup_repository_impl.dart';
import 'package:saddle/features/vehicle_settings/domain/enums/drive_backup_trigger.dart';

import '../../../../../helpers/in_memory_preferences_store.dart';
import '../../helpers/fake_drive_auth.dart';
import '../../helpers/fake_drive_server.dart';

class _Garage extends Mock implements IGarageStore {}

void main() {
  late AppDatabase database;
  late FakeDriveServer server;
  late FakeDriveAuth auth;
  late InMemoryPreferencesStore store;
  late InMemoryRideActivityStore activity;
  late _Garage garage;
  late DriveBackupRepositoryImpl repository;
  final now = DateTime(2026, 7, 1, 9);

  DriveBackupRepositoryImpl build() => DriveBackupRepositoryImpl(
    snapshot: DriveBackupSnapshot(database: database),
    auth: auth,
    files: DriveFilesDataSource(dio: server.dio),
    preferences: DriveBackupPreferences(preferences: store),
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

  setUp(() {
    database = AppDatabase(executor: NativeDatabase.memory());
    server = FakeDriveServer();
    auth = FakeDriveAuth();
    store = InMemoryPreferencesStore();
    activity = InMemoryRideActivityStore();
    garage = _Garage();
    when(garage.load).thenAnswer((_) async {});
    repository = build();
  });

  tearDown(() => database.close());

  test('keeps the connection and auto backup choice after a restart', () async {
    await repository.connect();
    await repository.setAutoBackup(enabled: true);

    final restarted = build();
    final status = (await restarted.restoreConnection())
        .getRight()
        .toNullable();

    expect(status?.email, 'rider@example.com');
    expect(status?.autoBackup, isTrue);
    expect(auth.restores, 1);
  });

  test('has auto backup off by default', () async {
    await repository.connect();

    expect(repository.status.autoBackup, isFalse);
  });

  test('does not touch Google at start when never connected', () async {
    await repository.restoreConnection();

    expect(auth.restores, 0);
    expect(server.requests, isEmpty);
  });

  test('shows the time of the newest backup after connecting', () async {
    server
      ..add(bytes: Uint8List(1), created: DateTime.utc(2026))
      ..add(bytes: Uint8List(1), created: DateTime.utc(2026, 3));

    await repository.connect();

    expect(repository.status.lastBackupAt, DateTime.utc(2026, 3).toLocal());
  });

  test('uploads a compressed backup and records when', () async {
    await addRide(id: 7);
    await repository.connect();

    final result = await repository.backup(trigger: DriveBackupTrigger.manual);

    expect(result.getRight().toNullable(), now);
    expect(repository.status.lastBackupAt, now);
    expect(server.files.values.single.bytes.take(2), [0x1f, 0x8b]);
  });

  test('keeps only the five newest backups', () async {
    await addRide(id: 7);
    await repository.connect();
    for (var month = 1; month <= 5; month++) {
      server.add(bytes: Uint8List(1), created: DateTime.utc(2025, month));
    }

    await repository.backup(trigger: DriveBackupTrigger.manual);

    expect(server.files, hasLength(DriveBackupRepositoryImpl.keep));
    expect(
      server.files.values.map((file) => file.created),
      isNot(contains(DateTime.utc(2025))),
    );
  });

  test('retries once with a fresh token when Drive rejects it', () async {
    await addRide(id: 7);
    await repository.connect();
    final stale = 'token${auth.issued}';
    server.rejectedTokens.add(stale);

    final result = await repository.backup(trigger: DriveBackupTrigger.manual);

    expect(result.isRight(), isTrue);
    expect(auth.cleared, [stale]);
  });

  test('asks for the token of the saved account', () async {
    await repository.connect();

    expect(auth.tokenRequests.last.account, 'rider@example.com');
  });

  test('skips an automatic backup when nothing changed', () async {
    await addRide(id: 7);
    await repository.connect();
    await repository.setAutoBackup(enabled: true);
    await repository.backup(trigger: DriveBackupTrigger.automatic);
    final requests = server.requests.length;

    await repository.backup(trigger: DriveBackupTrigger.automatic);

    expect(server.requests, hasLength(requests));
    expect(server.files, hasLength(1));
  });

  test('records an automatic failure without prompting', () async {
    await addRide(id: 7);
    await repository.connect();
    await repository.setAutoBackup(enabled: true);
    server.offline = true;

    await repository.backup(trigger: DriveBackupTrigger.automatic);

    expect(auth.tokenRequests.last.interactive, isFalse);
    expect(repository.status.autoBackupFailedAt, now);
    expect(
      repository.status.autoBackupFailureKey,
      LocaleKeys.features_driveBackup_errors_offline,
    );

    server.offline = false;
    await repository.backup(trigger: DriveBackupTrigger.automatic);

    expect(repository.status.autoBackupFailed, isFalse);
  });

  test('maps a full Drive to its own message', () async {
    await addRide(id: 7);
    await repository.connect();
    server
      ..failureStatus = 403
      ..failure = {
        'error': {
          'errors': [
            {'reason': 'storageQuotaExceeded'},
          ],
        },
      };

    final result = await repository.backup(trigger: DriveBackupTrigger.manual);

    expect(
      result.getLeft().toNullable()?.messageKey,
      LocaleKeys.features_driveBackup_errors_storageFull,
    );
  });

  test('reports a cancelled sign-in as cancelled', () async {
    auth.connectError = const RequestCancelledException();

    final result = await repository.connect();

    expect(result.getLeft().toNullable()?.type, FailureType.cancelled);
    expect(repository.status.connected, isFalse);
  });

  test('replaces local records with the latest backup', () async {
    await addRide(id: 7);
    await repository.connect();
    await repository.backup(trigger: DriveBackupTrigger.manual);
    await database.customStatement('DELETE FROM rides');
    await addRide(id: 9);

    final result = await repository.restore();

    expect(result.isRight(), isTrue);
    expect(await rideIds(), [7]);
    verify(garage.load).called(1);
  });

  test('restores a backup written by the earlier app version', () async {
    await addRide(id: 7);
    final contents = await DriveBackupSnapshot(database: database).export();
    server.add(
      name: 'saddle-backup.json',
      bytes: Uint8List.fromList(utf8.encode(contents)),
      created: DateTime.utc(2026),
    );
    await database.customStatement('DELETE FROM rides');
    await repository.connect();

    await repository.restore();

    expect(await rideIds(), [7]);
  });

  test('refuses to restore during a ride', () async {
    await addRide(id: 9);
    await repository.connect();
    activity.update(activity: const RideActivity(recording: true));

    final result = await repository.restore();

    expect(
      result.getLeft().toNullable()?.messageKey,
      LocaleKeys.features_driveBackup_errors_recording,
    );
    expect(await rideIds(), [9]);
  });

  test('says when the account has no backup', () async {
    await repository.connect();

    final result = await repository.restore();

    expect(
      result.getLeft().toNullable()?.messageKey,
      LocaleKeys.features_driveBackup_errors_noBackup,
    );
  });

  test('forgets the account and its history on disconnect', () async {
    await addRide(id: 7);
    await repository.connect();
    await repository.setAutoBackup(enabled: true);
    await repository.backup(trigger: DriveBackupTrigger.manual);

    await repository.disconnect();

    expect(repository.status.connected, isFalse);
    expect(repository.status.lastBackupAt, isNull);
    expect(repository.status.autoBackup, isFalse);
    expect(auth.signOuts, 1);
  });
}
