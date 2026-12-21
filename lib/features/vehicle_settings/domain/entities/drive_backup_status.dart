import 'package:freezed_annotation/freezed_annotation.dart';

part 'drive_backup_status.freezed.dart';

@freezed
abstract class DriveBackupStatus with _$DriveBackupStatus {
  const DriveBackupStatus._();

  const factory DriveBackupStatus({
    @Default(false) bool available,
    String? email,
    DateTime? lastBackupAt,
    @Default(false) bool autoBackup,
    DateTime? autoBackupFailedAt,
    String? autoBackupFailureKey,
  }) = _DriveBackupStatus;

  bool get connected => available && email != null;

  bool get autoBackupFailed =>
      autoBackupFailedAt != null && autoBackupFailureKey != null;
}
