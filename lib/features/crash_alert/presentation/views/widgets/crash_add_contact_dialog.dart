import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/presentation/presentation_exports.dart';
import '../../../domain/helpers/contact_number.dart';

class CrashAddContactDialog extends StatefulWidget {
  const CrashAddContactDialog({super.key});

  static Future<({String name, String number})?> show({
    required BuildContext context,
  }) => ModalService.showPopup<({String name, String number})>(
    context: context,
    builder: (_) => const CrashAddContactDialog(),
  );

  @override
  State<CrashAddContactDialog> createState() => _CrashAddContactDialogState();
}

class _CrashAddContactDialogState extends State<CrashAddContactDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _number = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _number.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.of(
        context,
      ).pop((name: _name.text.trim(), number: _number.text.trim()));
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return AppPopupDialog(
      title: LocaleKeys.features_crashAlert_addTitle.tr(),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: SaddleSpacing.sm,
          children: [
            Semantics(
              identifier: 'crash_alert_contact_name',
              child: TextFormField(
                key: const Key('crash_alert_contact_name'),
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: LocaleKeys.features_crashAlert_nameLabel.tr(),
                ),
                validator: (text) => (text ?? '').trim().isEmpty
                    ? LocaleKeys.features_crashAlert_nameRequired.tr()
                    : null,
              ),
            ),
            Semantics(
              identifier: 'crash_alert_contact_number',
              child: TextFormField(
                key: const Key('crash_alert_contact_number'),
                controller: _number,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: LocaleKeys.features_crashAlert_numberLabel.tr(),
                ),
                validator: (text) =>
                    ContactNumber.normalise(raw: text ?? '') == null
                    ? LocaleKeys.features_crashAlert_numberInvalid.tr()
                    : null,
                onFieldSubmitted: (_) => _submit(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        Semantics(
          identifier: 'crash_alert_contact_cancel',
          child: SaddleButton(
            key: const Key('crash_alert_contact_cancel'),
            variant: SaddleButtonVariant.ghost,
            label: LocaleKeys.common_words_cancel.tr(),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        Semantics(
          identifier: 'crash_alert_contact_save',
          child: SaddleButton(
            key: const Key('crash_alert_contact_save'),
            label: LocaleKeys.common_words_save.tr(),
            onPressed: _submit,
          ),
        ),
      ],
    );
  }
}
