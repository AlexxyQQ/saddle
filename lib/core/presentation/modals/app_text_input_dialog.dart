import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../config/constants/gen/locale_keys.g.dart';
import 'app_popup_dialog.dart';

class AppTextInputDialog extends StatefulWidget {
  const AppTextInputDialog({
    required this.title,
    required this.label,
    required this.fieldId,
    this.initialText = '',
    this.maxLength = 60,
    super.key,
  });

  final String title;
  final String label;
  final String fieldId;
  final String initialText;
  final int maxLength;

  @override
  State<AppTextInputDialog> createState() => _AppTextInputDialogState();
}

class _AppTextInputDialogState extends State<AppTextInputDialog> {
  late final _controller = TextEditingController(text: widget.initialText);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(_controller.text.trim());

  @override
  Widget build(BuildContext context) => AppPopupDialog(
    title: widget.title,
    content: Semantics(
      identifier: widget.fieldId,
      child: TextField(
        key: Key(widget.fieldId),
        controller: _controller,
        autofocus: true,
        maxLength: widget.maxLength,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(labelText: widget.label),
        onSubmitted: (_) => _submit(),
      ),
    ),
    actions: [
      Semantics(
        identifier: '${widget.fieldId}_cancel',
        child: TextButton(
          key: Key('${widget.fieldId}_cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(LocaleKeys.common_words_cancel.tr()),
        ),
      ),
      Semantics(
        identifier: '${widget.fieldId}_save',
        child: FilledButton(
          key: Key('${widget.fieldId}_save'),
          onPressed: _submit,
          child: Text(LocaleKeys.common_words_save.tr()),
        ),
      ),
    ],
  );
}
