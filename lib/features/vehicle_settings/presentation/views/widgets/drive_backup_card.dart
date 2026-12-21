import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/drive_backup_cubit.dart';
import '../../bloc/drive_backup_state.dart';
import 'drive_backup_connected.dart';
import 'drive_backup_feedback.dart';

class DriveBackupCard extends StatelessWidget {
  const DriveBackupCard({super.key});

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return BlocBuilder<DriveBackupCubit, DriveBackupState>(
      builder: (context, state) => SaddleCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: SaddleSpacing.sm,
          children: [
            Semantics(
              header: true,
              child: Text(
                LocaleKeys.features_driveBackup_title.tr(),
                style: SaddleType.of(context).bodyStrong,
              ),
            ),
            Text(
              state.description,
              style: SaddleType.of(
                context,
              ).callout.copyWith(color: SaddleColors.of(context).inkSecondary),
            ),
            if (state.status.connected)
              DriveBackupConnected(state: state)
            else if (state.status.available)
              Semantics(
                identifier: 'drive_backup_connect',
                child: SaddleButton(
                  key: const Key('drive_backup_connect'),
                  label: LocaleKeys.features_driveBackup_connect.tr(),
                  icon: Icons.add_to_drive,
                  loading: state.busy,
                  expand: true,
                  onPressed: state.busy
                      ? null
                      : context.read<DriveBackupCubit>().connect,
                ),
              ),
            DriveBackupFeedback(state: state),
          ],
        ),
      ),
    );
  }
}
