import 'package:freezed_annotation/freezed_annotation.dart';

part 'local_backup_status.freezed.dart';

@freezed
abstract class LocalBackupStatus with _$LocalBackupStatus {
  const LocalBackupStatus._();

  const factory LocalBackupStatus({
    DateTime? lastBackupAt,
    @Default(0) int backupCount,
    String? latestFileName,
    @Default(true) bool autoBackup,
    DateTime? autoBackupFailedAt,
    String? autoBackupFailureKey,
  }) = _LocalBackupStatus;

  bool get hasBackup => backupCount > 0 || lastBackupAt != null;

  bool get autoBackupFailed =>
      autoBackupFailedAt != null && autoBackupFailureKey != null;
}
