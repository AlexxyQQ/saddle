import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_ride_activity_store.dart';
import 'package:saddle/core/services/vehicle/domain/entities/ride_activity.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/local/local_backup_changes_data_source.dart';
import 'package:saddle/features/vehicle_settings/data/services/local_auto_backup_scheduler.dart';
import 'package:saddle/features/vehicle_settings/domain/entities/local_backup_status.dart';
import 'package:saddle/features/vehicle_settings/domain/enums/local_backup_trigger.dart';
import 'package:saddle/features/vehicle_settings/domain/repositories/local_backup_repository.dart';

class _Repository extends Mock implements ILocalBackupRepository {}

class _Changes extends Mock implements LocalBackupChangesDataSource {}

void main() {
  final ready = LocalBackupStatus(lastBackupAt: DateTime(2026), backupCount: 1);
  const debounce = LocalAutoBackupScheduler.defaultDebounce;
  late _Repository repository;
  late _Changes changes;
  late InMemoryRideActivityStore activity;
  late StreamController<void> updates;
  late StreamController<LocalBackupStatus> statuses;

  setUpAll(() => registerFallbackValue(LocalBackupTrigger.automatic));

  setUp(() {
    repository = _Repository();
    changes = _Changes();
    activity = InMemoryRideActivityStore();
    updates = StreamController<void>.broadcast(sync: true);
    statuses = StreamController<LocalBackupStatus>.broadcast(sync: true);
    when(() => repository.status).thenReturn(ready);
    when(() => repository.watchStatus()).thenAnswer((_) => statuses.stream);
    when(() => changes.watch()).thenAnswer((_) => updates.stream);
    when(
      () => repository.backup(trigger: any(named: 'trigger')),
    ).thenAnswer((_) async => Right<Failure, DateTime>(DateTime(2026)));
  });

  tearDown(() async {
    await updates.close();
    await statuses.close();
  });

  void run(void Function(FakeAsync async) body) => fakeAsync((async) {
    final scheduler = LocalAutoBackupScheduler(
      repository: repository,
      changes: changes,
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
    () => repository.backup(trigger: LocalBackupTrigger.automatic),
  ).called(1);

  test('backs up once after several data changes settle', () {
    run((async) {
      updates.add(null);
      async.elapse(debounce ~/ 2);
      updates.add(null);
      async.elapse(debounce ~/ 2);
      expectNoBackup();

      async.elapse(debounce);

      expectOneBackup();
    });
  });

  test('waits for an active ride to finish before backing up', () {
    run((async) {
      record(recording: true);
      async.flushMicrotasks();
      updates.add(null);
      async.elapse(debounce * 4);
      expectNoBackup();

      record(recording: false);
      async.elapse(debounce);

      expectOneBackup();
    });
  });

  test('does nothing when auto backup is off', () {
    when(() => repository.status).thenReturn(ready.copyWith(autoBackup: false));
    run((async) {
      updates.add(null);
      async.elapse(debounce * 2);

      expectNoBackup();
    });
  });

  test('schedules backup when auto backup is turned on', () {
    final disabled = ready.copyWith(autoBackup: false);
    when(() => repository.status).thenReturn(disabled);
    run((async) {
      when(() => repository.status).thenReturn(ready);
      statuses.add(ready);
      async.elapse(debounce);

      expectOneBackup();
    });
  });

  test('retries at start when the last automatic backup failed', () {
    when(() => repository.status).thenReturn(
      ready.copyWith(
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
