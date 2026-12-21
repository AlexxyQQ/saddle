import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/vehicle_settings/domain/entities/local_backup_status.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/backup_locally_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/export_local_backup_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/get_local_backup_status_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/restore_local_backup_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/set_local_auto_backup_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/watch_local_backup_status_use_case.dart';
import 'package:saddle/features/vehicle_settings/presentation/bloc/local_backup_cubit.dart';
import 'package:saddle/features/vehicle_settings/presentation/enums/local_backup_notice.dart';

class _GetStatus extends Mock implements GetLocalBackupStatusUseCase {}

class _WatchStatus extends Mock implements WatchLocalBackupStatusUseCase {}

class _Backup extends Mock implements BackupLocallyUseCase {}

class _Export extends Mock implements ExportLocalBackupUseCase {}

class _Restore extends Mock implements RestoreLocalBackupUseCase {}

class _SetAuto extends Mock implements SetLocalAutoBackupUseCase {}

void main() {
  late _GetStatus getStatus;
  late _WatchStatus watchStatus;
  late _Backup backup;
  late _Export exportFile;
  late _Restore restore;
  late _SetAuto setAuto;
  late StreamController<LocalBackupStatus> statuses;
  late LocalBackupCubit cubit;

  setUp(() {
    getStatus = _GetStatus();
    watchStatus = _WatchStatus();
    backup = _Backup();
    exportFile = _Export();
    restore = _Restore();
    setAuto = _SetAuto();
    statuses = StreamController<LocalBackupStatus>.broadcast();
    when(() => getStatus.current).thenReturn(const LocalBackupStatus());
    when(() => getStatus.call()).thenAnswer(
      (_) async => const Right<Failure, LocalBackupStatus>(LocalBackupStatus()),
    );
    when(() => watchStatus.call()).thenAnswer((_) => statuses.stream);
    when(
      () => backup.call(),
    ).thenAnswer((_) async => Right<Failure, DateTime>(DateTime(2026)));
    when(
      () => exportFile.call(),
    ).thenAnswer((_) async => Right<Failure, DateTime>(DateTime(2026)));
    when(
      () => restore.call(),
    ).thenAnswer((_) async => const Right<Failure, void>(null));
    when(
      () => setAuto.call(enabled: any(named: 'enabled')),
    ).thenAnswer((_) async => const Right<Failure, void>(null));

    cubit = LocalBackupCubit(
      status: getStatus,
      watchStatus: watchStatus,
      backup: backup,
      exportFile: exportFile,
      restore: restore,
      setAutoBackup: setAuto,
    );
  });

  tearDown(() async {
    await cubit.close();
    await statuses.close();
  });

  test('emits saved notice after local backup succeeds', () async {
    await cubit.backup();

    expect(cubit.state.notice, LocalBackupNotice.saved);
    expect(cubit.state.failure, isNull);
  });

  test('emits exported notice after exportFile succeeds', () async {
    await cubit.exportFile();

    expect(cubit.state.notice, LocalBackupNotice.exported);
    expect(cubit.state.failure, isNull);
  });

  test('emits restored notice after restore succeeds', () async {
    await cubit.restore();

    expect(cubit.state.notice, LocalBackupNotice.restored);
    expect(cubit.state.failure, isNull);
  });

  test('emits failure when backup fails', () async {
    const failure = Failure(
      messageKey: 'features.localBackup.errors.empty',
      type: FailureType.cache,
    );
    when(() => backup.call()).thenAnswer((_) async => const Left(failure));

    await cubit.backup();

    expect(cubit.state.failure, failure);
    expect(cubit.state.notice, isNull);
  });

  test('forwards auto backup toggle to use case', () async {
    await cubit.setAutoBackup(enabled: false);

    verify(() => setAuto.call(enabled: false)).called(1);
  });
}
