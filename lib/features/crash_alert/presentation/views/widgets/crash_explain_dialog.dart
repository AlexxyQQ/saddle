import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/presentation/presentation_exports.dart';

class CrashExplainDialog extends StatelessWidget {
  const CrashExplainDialog({required this.android, super.key});

  final bool android;

  static Future<bool?> show({
    required BuildContext context,
    required bool android,
  }) => ModalService.showPopup<bool>(
    context: context,
    builder: (_) => CrashExplainDialog(android: android),
  );

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final t = SaddleType.of(context);
    final c = SaddleColors.of(context);
    final style = t.body.copyWith(color: c.inkSecondary);
    return AppPopupDialog(
      title: LocaleKeys.features_crashAlert_explain_title.tr(),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: SaddleSpacing.md,
          children: [
            Text(
              LocaleKeys.features_crashAlert_explain_limits.tr(),
              style: style,
            ),
            Text(
              android
                  ? LocaleKeys.features_crashAlert_explain_androidWorks.tr()
                  : LocaleKeys.features_crashAlert_explain_iosWorks.tr(),
              style: style,
            ),
            Text(
              android
                  ? LocaleKeys.features_crashAlert_explain_androidSends.tr()
                  : LocaleKeys.features_crashAlert_explain_iosSends.tr(),
              style: style,
            ),
            Text(
              LocaleKeys.features_crashAlert_explain_noDial.tr(),
              style: style,
            ),
          ],
        ),
      ),
      actions: [
        Semantics(
          identifier: 'crash_alert_explain_cancel',
          child: SaddleButton(
            key: const Key('crash_alert_explain_cancel'),
            variant: SaddleButtonVariant.ghost,
            label: LocaleKeys.common_words_cancel.tr(),
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ),
        Semantics(
          identifier: 'crash_alert_explain_confirm',
          child: SaddleButton(
            key: const Key('crash_alert_explain_confirm'),
            label: LocaleKeys.features_crashAlert_explain_confirm.tr(),
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ),
      ],
    );
  }
}
