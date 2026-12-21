import 'package:easy_localization/easy_localization.dart';
import 'package:equatable/equatable.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/presentation/failure_text.dart';
import '../../domain/entities/drive_backup_status.dart';
import '../enums/drive_backup_notice.dart';
import '../enums/drive_backup_operation.dart';

class DriveBackupState extends Equatable {
  const DriveBackupState({
    required this.status,
    this.operation,
    this.notice,
    this.failure,
  });

  final DriveBackupStatus status;
  final DriveBackupOperation? operation;
  final DriveBackupNotice? notice;
  final Failure? failure;

  bool get busy => operation != null;

  String get description => status.available
      ? LocaleKeys.features_driveBackup_description.tr()
      : LocaleKeys.features_driveBackup_unavailable.tr();

  String? get feedback => failure?.displayText ?? notice?.message;

  String lastBackupText({required String locale}) {
    final at = status.lastBackupAt;
    return at == null
        ? LocaleKeys.features_driveBackup_neverBackedUp.tr()
        : LocaleKeys.features_driveBackup_lastBackup.tr(
            args: [dateText(at: at, locale: locale)],
          );
  }

  String? autoFailureText({required String locale}) {
    final at = status.autoBackupFailedAt;
    final reason = status.autoBackupFailureKey;
    return at == null || reason == null
        ? null
        : LocaleKeys.features_driveBackup_autoFailed.tr(
            args: [
              dateText(at: at, locale: locale),
              reason.tr(),
            ],
          );
  }

  String restoreMessage({required String locale}) {
    final at = status.lastBackupAt;
    return at == null
        ? LocaleKeys.features_driveBackup_restoreMessage.tr()
        : LocaleKeys.features_driveBackup_restoreMessageDated.tr(
            args: [dateText(at: at, locale: locale)],
          );
  }

  String dateText({required DateTime at, required String locale}) =>
      DateFormat.yMMMd(locale).add_jm().format(at);

  DriveBackupState withStatus({required DriveBackupStatus status}) =>
      DriveBackupState(
        status: status,
        operation: operation,
        notice: notice,
        failure: failure,
      );

  @override
  List<Object?> get props => [status, operation, notice, failure];
}
