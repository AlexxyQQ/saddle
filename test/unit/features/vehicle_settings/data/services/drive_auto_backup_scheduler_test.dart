import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_ride_activity_store.dart';
import 'package:saddle/core/services/vehicle/domain/entities/ride_activity.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/local/drive_ride_saves_data_source.dart';
import 'package:saddle/features/vehicle_settings/data/services/drive_auto_backup_scheduler.dart';
import 'package:saddle/features/vehicle_settings/domain/entities/drive_backup_status.dart';
import 'package:saddle/features/vehicle_settings/domain/enums/drive_backup_trigger.dart';
import 'package:saddle/features/vehicle_settings/domain/repositories/drive_backup_repository.dart';

class _Repository extends Mock implements IDriveBackupRepository {}

class _RideSaves extends Mock implements DriveRideSavesDataSource {}

void main() {
  const connected = DriveBackupStatus(
    available: true,
    email: 'rider@example.com',
    autoBackup: true,
  );
  const debounce = DriveAutoBackupScheduler.defaultDebounce;
  late _Repository repository;
  late _RideSaves rideSaves;
  late InMemoryRideActivityStore activity;
  late StreamController<void> saves;

  setUpAll(() => registerFallbackValue(DriveBackupTrigger.automatic));

  setUp(() {
    repository = _Repository();
    rideSaves = _RideSaves();
    activity = InMemoryRideActivityStore();
    saves = StreamController<void>.broadcast(sync: true);
    when(() => repository.status).thenReturn(connected);
    when(() => rideSaves.watch()).thenAnswer((_) => saves.stream);
    when(
      () => repository.backup(trigger: any(named: 'trigger')),
    ).thenAnswer((_) async => Right<Failure, DateTime>(DateTime(2026)));
  });

  tearDown(() => saves.close());

  void run(void Function(FakeAsync async) body) => fakeAsync((async) {
    final scheduler = DriveAutoBackupScheduler(
      repository: repository,
      rideSaves: rideSaves,
      activity: activity,
    )..start();
    body(async);
    unawaited(scheduler.stop());
    async.flushMicrotasks();
  });

  void record({required bool recording}) =>
      activity.update(activity: RideActivity(recording: recording));

  void expectNoBackup() =>
      verifyNever(() => repository.backup(trigger: any(named: 'trigger')));

  void expectOneBackup() => verify(
    () => repository.backup(trigger: DriveBackupTrigger.automatic),
  ).called(1);

  test('backs up once after several saves settle', () {
    run((async) {
      saves.add(null);
      async.elapse(debounce ~/ 2);
      saves.add(null);
      async.elapse(debounce ~/ 2);
      expectNoBackup();

      async.elapse(debounce);

      expectOneBackup();
    });
  });

  test('waits for the recording to finish', () {
    run((async) {
      record(recording: true);
      async.flushMicrotasks();
      saves.add(null);
      async.elapse(debounce * 4);
      expectNoBackup();

      record(recording: false);
      async.elapse(debounce);

      expectOneBackup();
    });
  });

  test('holds a scheduled backup when a new ride starts', () {
    run((async) {
      saves.add(null);
      record(recording: true);
      async.elapse(debounce * 4);

      expectNoBackup();
    });
  });

  test('does nothing when auto backup is off', () {
    when(
      () => repository.status,
    ).thenReturn(connected.copyWith(autoBackup: false));
    run((async) {
      saves.add(null);
      async.elapse(debounce * 2);

      expectNoBackup();
    });
  });

  test('does nothing when Drive is not connected', () {
    when(() => repository.status).thenReturn(connected.copyWith(email: null));
    run((async) {
      saves.add(null);
      async.elapse(debounce * 2);

      expectNoBackup();
    });
  });

  test('retries at start when the last automatic backup failed', () {
    when(() => repository.status).thenReturn(
      connected.copyWith(
        autoBackupFailedAt: DateTime(2026),
        autoBackupFailureKey: 'key',
      ),
    );
    run((async) {
      async.elapse(debounce);

      expectOneBackup();
    });
  });
}
