import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/presentation/presentation_exports.dart';
import '../../../domain/entities/care_record.dart';
import '../../enums/care_item_content.dart';
import '../../formatters/care_record_input.dart';
import '../../formatters/fill_input.dart';

class CareItemDialog extends StatefulWidget {
  const CareItemDialog({
    required this.record,
    this.odometerTenths,
    this.doneNowText,
    super.key,
  });

  final CareRecord record;
  final int? odometerTenths;
  final String? doneNowText;

  static Future<CareRecord?> show({
    required BuildContext context,
    required CareRecord record,
    int? odometerTenths,
    String? doneNowText,
  }) => ModalService.showPopup<CareRecord>(
    context: context,
    builder: (_) => CareItemDialog(
      record: record,
      odometerTenths: odometerTenths,
      doneNowText: doneNowText,
    ),
  );

  @override
  State<CareItemDialog> createState() => _CareItemDialogState();
}

class _CareItemDialogState extends State<CareItemDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _every = TextEditingController(
    text: CareRecordInput.everyText(record: widget.record),
  );
  late final _done = TextEditingController(
    text: CareRecordInput.kmText(tenths: widget.record.doneOdometerTenths),
  );

  @override
  void dispose() {
    _every.dispose();
    _done.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    unawaited(Haptics.play(SaddleHaptic.success));
    Navigator.of(context).pop(
      CareRecordInput.record(
        record: widget.record,
        every: _every.text,
        done: _done.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const keyboard = TextInputType.numberWithOptions(decimal: true);
    final odometer = widget.odometerTenths;
    final doneNow = widget.doneNowText;
    return AppPopupDialog(
      title: widget.record.item.title,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: SaddleSpacing.sm,
          children: [
            Semantics(
              identifier: 'care_item_every',
              child: TextFormField(
                key: const Key('care_item_every'),
                controller: _every,
                keyboardType: keyboard,
                decoration: InputDecoration(
                  labelText: LocaleKeys.features_care_itemEvery.tr(),
                ),
                validator: (text) => FillInput.optionalError(text: text ?? ''),
              ),
            ),
            Semantics(
              identifier: 'care_item_done_at',
              child: TextFormField(
                key: const Key('care_item_done_at'),
                controller: _done,
                keyboardType: keyboard,
                decoration: InputDecoration(
                  labelText: LocaleKeys.features_care_itemDoneAt.tr(),
                ),
                validator: (text) => FillInput.optionalError(text: text ?? ''),
              ),
            ),
            if (odometer != null && doneNow != null)
              Semantics(
                identifier: 'care_item_done_now',
                child: SaddleButton(
                  key: const Key('care_item_done_now'),
                  variant: SaddleButtonVariant.tonal,
                  size: SaddleButtonSize.compact,
                  label: doneNow,
                  onPressed: () {
                    unawaited(Haptics.play(SaddleHaptic.selection));
                    _done.text = CareRecordInput.kmText(tenths: odometer);
                  },
                ),
              ),
          ],
        ),
      ),
      actions: [
        Semantics(
          identifier: 'care_item_cancel',
          child: SaddleButton(
            key: const Key('care_item_cancel'),
            variant: SaddleButtonVariant.ghost,
            label: LocaleKeys.common_words_cancel.tr(),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        Semantics(
          identifier: 'care_item_save',
          child: SaddleButton(
            key: const Key('care_item_save'),
            label: LocaleKeys.common_words_save.tr(),
            onPressed: _submit,
          ),
        ),
      ],
    );
  }
}
