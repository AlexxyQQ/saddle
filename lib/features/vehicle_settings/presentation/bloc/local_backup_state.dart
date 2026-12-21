import 'package:easy_localization/easy_localization.dart';
import 'package:equatable/equatable.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/presentation/failure_text.dart';
import '../../domain/entities/local_backup_status.dart';
import '../enums/local_backup_notice.dart';
import '../enums/local_backup_operation.dart';

class LocalBackupState extends Equatable {
  const LocalBackupState({
    required this.status,
    this.operation,
    this.notice,
    this.failure,
  });

  final LocalBackupStatus status;
  final LocalBackupOperation? operation;
  final LocalBackupNotice? notice;
  final Failure? failure;

  bool get busy => operation != null;

  String? get feedback => failure?.displayText ?? notice?.message;

  String lastBackupText({required String locale}) {
    final at = status.lastBackupAt;
    return at == null
        ? LocaleKeys.features_localBackup_neverBackedUp.tr()
        : LocaleKeys.features_localBackup_lastBackup.tr(
            args: [dateText(at: at, locale: locale)],
          );
  }

  String? backupCountText() => status.backupCount > 0
      ? LocaleKeys.features_localBackup_backupCount.tr(
          args: ['${status.backupCount}'],
        )
      : null;

  String? autoFailureText({required String locale}) {
    final at = status.autoBackupFailedAt;
    final reason = status.autoBackupFailureKey;
    return at == null || reason == null
        ? null
        : LocaleKeys.features_localBackup_autoFailed.tr(
            args: [
              dateText(at: at, locale: locale),
              reason.tr(),
            ],
          );
  }

  String restoreMessage({required String locale}) {
    final at = status.lastBackupAt;
    return at == null
        ? LocaleKeys.features_localBackup_restoreMessage.tr()
        : LocaleKeys.features_localBackup_restoreMessageDated.tr(
            args: [dateText(at: at, locale: locale)],
          );
  }

  String dateText({required DateTime at, required String locale}) =>
      DateFormat.yMMMd(locale).add_jm().format(at);

  LocalBackupState withStatus({required LocalBackupStatus status}) =>
      LocalBackupState(
        status: status,
        operation: operation,
        notice: notice,
        failure: failure,
      );

  @override
  List<Object?> get props => [status, operation, notice, failure];
}
