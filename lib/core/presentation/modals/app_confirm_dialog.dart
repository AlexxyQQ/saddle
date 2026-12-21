import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../config/constants/gen/locale_keys.g.dart';
import '../design/tokens/tokens.dart';
import 'app_popup_dialog.dart';

class AppConfirmDialog extends StatelessWidget {
  const AppConfirmDialog({
    required this.message,
    required this.confirmLabel,
    required this.confirmId,
    this.title,
    this.destructive = false,
    super.key,
  });

  final String? title;
  final String message;
  final String confirmLabel;
  final String confirmId;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppPopupDialog(
      title: title,
      content: Text(
        message,
        style: SaddleType.of(
          context,
        ).body.copyWith(color: SaddleColors.of(context).inkSecondary),
      ),
      actions: [
        Semantics(
          identifier: '${confirmId}_cancel',
          child: TextButton(
            key: Key('${confirmId}_cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(LocaleKeys.common_words_cancel.tr()),
          ),
        ),
        Semantics(
          identifier: confirmId,
          child: FilledButton(
            key: Key(confirmId),
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: scheme.error,
                    foregroundColor: scheme.onError,
                  )
                : null,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel),
          ),
        ),
      ],
    );
  }
}
