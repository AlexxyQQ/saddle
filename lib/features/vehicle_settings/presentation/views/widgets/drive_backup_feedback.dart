import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../bloc/drive_backup_state.dart';

class DriveBackupFeedback extends StatelessWidget {
  const DriveBackupFeedback({required this.state, super.key});

  final DriveBackupState state;

  @override
  Widget build(BuildContext context) {
    final colors = SaddleColors.of(context);
    final operation = state.operation;
    final feedback = state.feedback;
    final autoFailure = state.autoFailureText(
      locale: Localizations.localeOf(context).toString(),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: SaddleSpacing.sm,
      children: [
        if (operation != null) ...[
          LinearProgressIndicator(semanticsLabel: operation.label),
          Text(operation.label),
        ],
        if (feedback != null)
          Semantics(
            liveRegion: true,
            child: Text(
              feedback,
              key: const Key('drive_backup_feedback'),
              style: state.failure == null
                  ? null
                  : TextStyle(color: colors.danger),
            ),
          )
        else if (autoFailure != null && operation == null)
          Semantics(
            liveRegion: true,
            child: Text(
              autoFailure,
              key: const Key('drive_backup_auto_failure'),
              style: TextStyle(color: colors.danger),
            ),
          ),
      ],
    );
  }
}
