import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/typedef.dart';
import '../../../../core/services/logger/data/app_logger.dart';
import '../../domain/entities/local_backup_status.dart';
import '../../domain/usecases/backup_locally_use_case.dart';
import '../../domain/usecases/export_local_backup_use_case.dart';
import '../../domain/usecases/get_local_backup_status_use_case.dart';
import '../../domain/usecases/restore_local_backup_use_case.dart';
import '../../domain/usecases/set_local_auto_backup_use_case.dart';
import '../../domain/usecases/watch_local_backup_status_use_case.dart';
import '../enums/local_backup_notice.dart';
import '../enums/local_backup_operation.dart';
import 'local_backup_state.dart';

@injectable
class LocalBackupCubit extends Cubit<LocalBackupState> {
  LocalBackupCubit({
    required GetLocalBackupStatusUseCase status,
    required WatchLocalBackupStatusUseCase watchStatus,
    required BackupLocallyUseCase backup,
    required ExportLocalBackupUseCase exportFile,
    required RestoreLocalBackupUseCase restore,
    required SetLocalAutoBackupUseCase setAutoBackup,
  }) : _backup = backup,
       _exportFile = exportFile,
       _restore = restore,
       _setAutoBackup = setAutoBackup,
       super(LocalBackupState(status: status.current)) {
    _statuses = watchStatus().listen(
      (next) {
        if (!isClosed) {
          emit(state.withStatus(status: next));
        }
      },
      onError: (Object error, StackTrace stackTrace) => AppLogger.warning(
        'Local backup status stream failed',
        error: error,
        stackTrace: stackTrace,
      ),
    );
    unawaited(
      status()
          .then(
            (result) => result.match(
              (failure) => AppLogger.warning(
                'Local backup status refresh failed: ${failure.messageKey}',
              ),
              (_) {},
            ),
          )
          .catchError(
            (Object error, StackTrace stackTrace) => AppLogger.warning(
              'Local backup status refresh failed',
              error: error,
              stackTrace: stackTrace,
            ),
          ),
    );
  }

  final BackupLocallyUseCase _backup;
  final ExportLocalBackupUseCase _exportFile;
  final RestoreLocalBackupUseCase _restore;
  final SetLocalAutoBackupUseCase _setAutoBackup;
  late final StreamSubscription<LocalBackupStatus> _statuses;

  Future<void> backup() => _run(
    operation: LocalBackupOperation.saving,
    action: _backup.call,
    notice: LocalBackupNotice.saved,
  );

  Future<void> exportFile() => _run(
    operation: LocalBackupOperation.exporting,
    action: _exportFile.call,
    notice: LocalBackupNotice.exported,
  );

  Future<void> restore() => _run(
    operation: LocalBackupOperation.restoring,
    action: _restore.call,
    notice: LocalBackupNotice.restored,
  );

  Future<void> setAutoBackup({required bool enabled}) async {
    final result = await _setAutoBackup(enabled: enabled);
    if (isClosed) {
      return;
    }
    result.match(
      (failure) => emit(
        LocalBackupState(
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
    required LocalBackupOperation operation,
    required ResultFuture<void> Function() action,
    LocalBackupNotice? notice,
  }) async {
    if (state.busy) {
      return;
    }
    emit(LocalBackupState(status: state.status, operation: operation));
    final result = await action();
    if (isClosed) {
      return;
    }
    emit(
      result.fold(
        (failure) => LocalBackupState(
          status: state.status,
          failure: failure.type == FailureType.cancelled ? null : failure,
        ),
        (_) => LocalBackupState(status: state.status, notice: notice),
      ),
    );
  }
}
