import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/vehicle_settings/domain/entities/drive_backup_status.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/backup_to_drive_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/connect_drive_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/disconnect_drive_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/get_drive_connection_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/restore_from_drive_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/set_drive_auto_backup_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/watch_drive_backup_status_use_case.dart';
import 'package:saddle/features/vehicle_settings/presentation/bloc/drive_backup_cubit.dart';
import 'package:saddle/features/vehicle_settings/presentation/bloc/drive_backup_state.dart';
import 'package:saddle/features/vehicle_settings/presentation/enums/drive_backup_notice.dart';
import 'package:saddle/features/vehicle_settings/presentation/enums/drive_backup_operation.dart';

class _Connection extends Mock implements GetDriveConnectionUseCase {}

class _Watch extends Mock implements WatchDriveBackupStatusUseCase {}

class _Connect extends Mock implements ConnectDriveUseCase {}

class _Disconnect extends Mock implements DisconnectDriveUseCase {}

class _Backup extends Mock implements BackupToDriveUseCase {}

class _Restore extends Mock implements RestoreFromDriveUseCase {}

class _SetAuto extends Mock implements SetDriveAutoBackupUseCase {}

void main() {
  const status = DriveBackupStatus(available: true, email: 'rider@example.com');
  const offline = Failure(messageKey: 'offline', type: FailureType.network);
  const cancelled = Failure(
    messageKey: 'cancelled',
    type: FailureType.cancelled,
  );
  late _Connection connection;
  late _Watch watch;
  late _Connect connect;
  late _Backup backup;
  late _Restore restore;
  late _SetAuto setAuto;
  late StreamController<DriveBackupStatus> statuses;

  setUp(() {
    connection = _Connection();
    watch = _Watch();
    connect = _Connect();
    backup = _Backup();
    restore = _Restore();
    setAuto = _SetAuto();
    statuses = StreamController<DriveBackupStatus>.broadcast();
    when(() => connection.current).thenReturn(status);
    when(() => watch()).thenAnswer((_) => statuses.stream);
  });

  tearDown(() => statuses.close());

  DriveBackupCubit build() => DriveBackupCubit(
    connection: connection,
    watchStatus: watch,
    connect: connect,
    disconnect: _Disconnect(),
    backup: backup,
    restore: restore,
    setAutoBackup: setAuto,
  );

  blocTest<DriveBackupCubit, DriveBackupState>(
    'follows status changes from the repository',
    build: build,
    act: (_) => statuses.add(status.copyWith(autoBackup: true)),
    expect: () => [DriveBackupState(status: status.copyWith(autoBackup: true))],
  );

  blocTest<DriveBackupCubit, DriveBackupState>(
    'reports a finished backup',
    setUp: () => when(
      () => backup(),
    ).thenAnswer((_) async => Right<Failure, DateTime>(DateTime(2026))),
    build: build,
    act: (cubit) => cubit.backup(),
    expect: () => const [
      DriveBackupState(
        status: status,
        operation: DriveBackupOperation.backingUp,
      ),
      DriveBackupState(status: status, notice: DriveBackupNotice.saved),
    ],
  );

  blocTest<DriveBackupCubit, DriveBackupState>(
    'shows why a restore failed',
    setUp: () => when(
      () => restore(),
    ).thenAnswer((_) async => const Left<Failure, void>(offline)),
    build: build,
    act: (cubit) => cubit.restore(),
    expect: () => const [
      DriveBackupState(
        status: status,
        operation: DriveBackupOperation.restoring,
      ),
      DriveBackupState(status: status, failure: offline),
    ],
  );

  blocTest<DriveBackupCubit, DriveBackupState>(
    'treats a cancelled sign-in as nothing happening',
    setUp: () => when(
      () => connect(),
    ).thenAnswer((_) async => const Left<Failure, void>(cancelled)),
    build: build,
    act: (cubit) => cubit.connect(),
    expect: () => const [
      DriveBackupState(
        status: status,
        operation: DriveBackupOperation.connecting,
      ),
      DriveBackupState(status: status),
    ],
  );

  blocTest<DriveBackupCubit, DriveBackupState>(
    'forwards the auto backup choice without blocking the card',
    setUp: () => when(
      () => setAuto(enabled: true),
    ).thenAnswer((_) async => const Right<Failure, void>(null)),
    build: build,
    act: (cubit) => cubit.setAutoBackup(enabled: true),
    expect: () => const <DriveBackupState>[],
    verify: (_) => verify(() => setAuto(enabled: true)).called(1),
  );
}
