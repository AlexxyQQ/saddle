import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/typedef.dart';
import '../../../../core/services/logger/data/app_logger.dart';
import '../../domain/entities/drive_backup_status.dart';
import '../../domain/usecases/backup_to_drive_use_case.dart';
import '../../domain/usecases/connect_drive_use_case.dart';
import '../../domain/usecases/disconnect_drive_use_case.dart';
import '../../domain/usecases/get_drive_connection_use_case.dart';
import '../../domain/usecases/restore_from_drive_use_case.dart';
import '../../domain/usecases/set_drive_auto_backup_use_case.dart';
import '../../domain/usecases/watch_drive_backup_status_use_case.dart';
import '../enums/drive_backup_notice.dart';
import '../enums/drive_backup_operation.dart';
import 'drive_backup_state.dart';

@injectable
class DriveBackupCubit extends Cubit<DriveBackupState> {
  DriveBackupCubit({
    required GetDriveConnectionUseCase connection,
    required WatchDriveBackupStatusUseCase watchStatus,
    required ConnectDriveUseCase connect,
    required DisconnectDriveUseCase disconnect,
    required BackupToDriveUseCase backup,
    required RestoreFromDriveUseCase restore,
    required SetDriveAutoBackupUseCase setAutoBackup,
  }) : _connect = connect,
       _disconnect = disconnect,
       _backup = backup,
       _restore = restore,
       _setAutoBackup = setAutoBackup,
       super(DriveBackupState(status: connection.current)) {
    _statuses = watchStatus().listen(
      (status) {
        if (!isClosed) {
          emit(state.withStatus(status: status));
        }
      },
      onError: (Object error, StackTrace stackTrace) => AppLogger.warning(
        'Drive backup status stream failed',
        error: error,
        stackTrace: stackTrace,
      ),
    );
  }

  final ConnectDriveUseCase _connect;
  final DisconnectDriveUseCase _disconnect;
  final BackupToDriveUseCase _backup;
  final RestoreFromDriveUseCase _restore;
  final SetDriveAutoBackupUseCase _setAutoBackup;
  late final StreamSubscription<DriveBackupStatus> _statuses;

  Future<void> connect() =>
      _run(operation: DriveBackupOperation.connecting, action: _connect.call);

  Future<void> disconnect() => _run(
    operation: DriveBackupOperation.disconnecting,
    action: _disconnect.call,
  );

  Future<void> backup() => _run(
    operation: DriveBackupOperation.backingUp,
    action: _backup.call,
    notice: DriveBackupNotice.saved,
  );

  Future<void> restore() => _run(
    operation: DriveBackupOperation.restoring,
    action: _restore.call,
    notice: DriveBackupNotice.restored,
  );

  Future<void> setAutoBackup({required bool enabled}) async {
    final result = await _setAutoBackup(enabled: enabled);
    if (isClosed) {
      return;
    }
    result.match(
      (failure) => emit(
        DriveBackupState(
          status: state.status,
          operation: state.operation,
          failure: failure,
        ),
      ),
      (_) {},
    );
  }

  @override
  Future<void> close() async {
    await _statuses.cancel();
    return super.close();
  }

  Future<void> _run({
    required DriveBackupOperation operation,
    required ResultFuture<void> Function() action,
    DriveBackupNotice? notice,
  }) async {
    if (state.busy) {
      return;
    }
    emit(DriveBackupState(status: state.status, operation: operation));
    final result = await action();
    if (isClosed) {
      return;
    }
    emit(
      result.fold(
        (failure) => DriveBackupState(
          status: state.status,
          failure: failure.type == FailureType.cancelled ? null : failure,
        ),
        (_) => DriveBackupState(status: state.status, notice: notice),
      ),
    );
  }
}
