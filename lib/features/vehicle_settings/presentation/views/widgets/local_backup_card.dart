import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/presentation/presentation_exports.dart';
import '../../bloc/local_backup_cubit.dart';
import '../../bloc/local_backup_state.dart';
import 'local_backup_feedback.dart';
import 'vehicle_toggle_row.dart';

class LocalBackupCard extends StatelessWidget {
  const LocalBackupCard({super.key});

  Future<void> _confirmRestore(
    BuildContext context,
    LocalBackupState state,
  ) async {
    final cubit = context.read<LocalBackupCubit>();
    final confirmed = await ModalService.showPopup<bool>(
      context: context,
      builder: (_) => AppConfirmDialog(
        title: LocaleKeys.features_localBackup_restoreTitle.tr(),
        message: state.restoreMessage(
          locale: Localizations.localeOf(context).toString(),
        ),
        confirmLabel: LocaleKeys.features_localBackup_restoreConfirm.tr(),
        confirmId: 'local_backup_restore_confirm',
        destructive: true,
      ),
    );
    if (confirmed ?? false) {
      await cubit.restore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    return BlocBuilder<LocalBackupCubit, LocalBackupState>(
      builder: (context, state) {
        final cubit = context.read<LocalBackupCubit>();
        final countText = state.backupCountText();
        return SaddleCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: SaddleSpacing.sm,
            children: [
              Semantics(
                header: true,
                child: Text(
                  LocaleKeys.features_localBackup_title.tr(),
                  style: SaddleType.of(context).bodyStrong,
                ),
              ),
              Text(
                LocaleKeys.features_localBackup_description.tr(),
                style: SaddleType.of(context).callout.copyWith(
                  color: SaddleColors.of(context).inkSecondary,
                ),
              ),
              Text(
                state.lastBackupText(locale: locale),
                key: const Key('local_backup_last'),
              ),
              if (countText != null)
                Text(
                  countText,
                  key: const Key('local_backup_count'),
                  style: SaddleType.of(context).callout.copyWith(
                    color: SaddleColors.of(context).inkSecondary,
                  ),
                ),
              VehicleToggleRow(
                id: 'local_backup_auto',
                icon: Icons.autorenew_rounded,
                title: LocaleKeys.features_localBackup_autoBackup.tr(),
                subtitle: LocaleKeys.features_localBackup_autoBackupHint.tr(),
                value: state.status.autoBackup,
                onChanged: (value) =>
                    unawaited(cubit.setAutoBackup(enabled: value)),
              ),
              Semantics(
                identifier: 'local_backup_save',
                child: SaddleButton(
                  key: const Key('local_backup_save'),
                  label: LocaleKeys.features_localBackup_save.tr(),
                  icon: Icons.save_outlined,
                  expand: true,
                  onPressed: state.busy ? null : cubit.backup,
                ),
              ),
              Semantics(
                identifier: 'local_backup_export',
                child: SaddleButton(
                  key: const Key('local_backup_export'),
                  label: LocaleKeys.features_localBackup_export.tr(),
                  icon: Icons.ios_share_rounded,
                  variant: SaddleButtonVariant.secondary,
                  expand: true,
                  onPressed: state.busy ? null : cubit.exportFile,
                ),
              ),
              if (state.status.hasBackup)
                Semantics(
                  identifier: 'local_backup_restore',
                  child: SaddleButton(
                    key: const Key('local_backup_restore'),
                    label: LocaleKeys.features_localBackup_restore.tr(),
                    icon: Icons.restore_rounded,
                    variant: SaddleButtonVariant.ghost,
                    expand: true,
                    onPressed: state.busy
                        ? null
                        : () => unawaited(_confirmRestore(context, state)),
                  ),
                ),
              LocalBackupFeedback(state: state),
            ],
          ),
        );
      },
    );
  }
}
