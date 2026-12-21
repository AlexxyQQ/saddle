import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/presentation/presentation_exports.dart';
import '../../bloc/drive_backup_cubit.dart';
import '../../bloc/drive_backup_state.dart';
import 'vehicle_toggle_row.dart';

class DriveBackupConnected extends StatelessWidget {
  const DriveBackupConnected({required this.state, super.key});

  final DriveBackupState state;

  Future<void> _confirmRestore(BuildContext context) async {
    final cubit = context.read<DriveBackupCubit>();
    final confirmed = await ModalService.showPopup<bool>(
      context: context,
      builder: (_) => AppConfirmDialog(
        title: LocaleKeys.features_driveBackup_restoreTitle.tr(),
        message: state.restoreMessage(
          locale: Localizations.localeOf(context).toString(),
        ),
        confirmLabel: LocaleKeys.features_driveBackup_restoreConfirm.tr(),
        confirmId: 'drive_backup_restore_confirm',
        destructive: true,
      ),
    );
    if (confirmed ?? false) {
      await cubit.restore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DriveBackupCubit>();
    final locale = Localizations.localeOf(context).toString();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: SaddleSpacing.sm,
      children: [
        Text(
          LocaleKeys.features_driveBackup_account.tr(
            args: [state.status.email ?? ''],
          ),
          key: const Key('drive_backup_account'),
        ),
        Text(
          state.lastBackupText(locale: locale),
          key: const Key('drive_backup_last'),
        ),
        VehicleToggleRow(
          id: 'drive_backup_auto',
          icon: Icons.cloud_sync_outlined,
          title: LocaleKeys.features_driveBackup_autoBackup.tr(),
          subtitle: LocaleKeys.features_driveBackup_autoBackupHint.tr(),
          value: state.status.autoBackup,
          onChanged: (value) => unawaited(cubit.setAutoBackup(enabled: value)),
        ),
        Semantics(
          identifier: 'drive_backup_upload',
          child: SaddleButton(
            key: const Key('drive_backup_upload'),
            label: LocaleKeys.features_driveBackup_backup.tr(),
            icon: Icons.cloud_upload_outlined,
            expand: true,
            onPressed: state.busy ? null : cubit.backup,
          ),
        ),
        Semantics(
          identifier: 'drive_backup_restore',
          child: SaddleButton(
            key: const Key('drive_backup_restore'),
            label: LocaleKeys.features_driveBackup_restore.tr(),
            icon: Icons.cloud_download_outlined,
            variant: SaddleButtonVariant.secondary,
            expand: true,
            onPressed: state.busy
                ? null
                : () => unawaited(_confirmRestore(context)),
          ),
        ),
        Semantics(
          identifier: 'drive_backup_disconnect',
          child: SaddleButton(
            key: const Key('drive_backup_disconnect'),
            label: LocaleKeys.features_driveBackup_disconnect.tr(),
            variant: SaddleButtonVariant.ghost,
            expand: true,
            onPressed: state.busy ? null : cubit.disconnect,
          ),
        ),
      ],
    );
  }
}
