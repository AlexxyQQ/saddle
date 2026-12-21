import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/presentation/presentation_exports.dart';
import '../../../domain/entities/fill.dart';
import '../../../domain/params/add_fill_params.dart';
import '../../formatters/fill_input.dart';
import 'care_toggle_row.dart';

class AddFillDialog extends StatefulWidget {
  const AddFillDialog({this.odometerKm, this.fill, super.key});

  final double? odometerKm;
  final Fill? fill;

  static Future<AddFillParams?> show({
    required BuildContext context,
    double? odometerKm,
    Fill? fill,
  }) => ModalService.showPopup<AddFillParams>(
    context: context,
    builder: (_) => AddFillDialog(odometerKm: odometerKm, fill: fill),
  );

  @override
  State<AddFillDialog> createState() => _AddFillDialogState();
}

class _AddFillDialogState extends State<AddFillDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _odometer = TextEditingController(
    text:
        (widget.fill == null
                ? widget.odometerKm
                : widget.fill!.odometerTenths / 10)
            ?.toStringAsFixed(1) ??
        '',
  );
  late final _litres = TextEditingController(
    text: FillInput.text(value: widget.fill?.litres),
  );
  late final _cost = TextEditingController(
    text: FillInput.text(value: widget.fill?.cost),
  );
  late bool _full = widget.fill?.full ?? true;

  @override
  void dispose() {
    _odometer.dispose();
    _litres.dispose();
    _cost.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    unawaited(Haptics.play(SaddleHaptic.success));
    Navigator.of(context).pop(
      FillInput.params(
        odometer: _odometer.text,
        litres: _litres.text,
        cost: _cost.text,
        full: _full,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const keyboard = TextInputType.numberWithOptions(decimal: true);
    return AppPopupDialog(
      title: widget.fill == null
          ? LocaleKeys.features_care_addFill.tr()
          : LocaleKeys.features_care_editFill.tr(),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: SaddleSpacing.sm,
          children: [
            Semantics(
              identifier: 'care_fill_odometer',
              child: TextFormField(
                key: const Key('care_fill_odometer'),
                controller: _odometer,
                keyboardType: keyboard,
                decoration: InputDecoration(
                  labelText: LocaleKeys.features_care_fillOdometer.tr(),
                ),
                validator: (text) => FillInput.odometerError(text: text ?? ''),
              ),
            ),
            Semantics(
              identifier: 'care_fill_litres',
              child: TextFormField(
                key: const Key('care_fill_litres'),
                controller: _litres,
                keyboardType: keyboard,
                decoration: InputDecoration(
                  labelText: LocaleKeys.features_care_fillLitres.tr(),
                ),
                validator: (text) => FillInput.optionalError(text: text ?? ''),
              ),
            ),
            Semantics(
              identifier: 'care_fill_cost',
              child: TextFormField(
                key: const Key('care_fill_cost'),
                controller: _cost,
                keyboardType: keyboard,
                decoration: InputDecoration(
                  labelText: LocaleKeys.features_care_fillCost.tr(),
                ),
                validator: (text) => FillInput.optionalError(text: text ?? ''),
              ),
            ),
            CareToggleRow(
              id: 'care_fill_full',
              title: LocaleKeys.features_care_fillFull.tr(),
              subtitle: LocaleKeys.features_care_fillFullHint.tr(),
              value: _full,
              onChanged: (value) => setState(() => _full = value),
            ),
          ],
        ),
      ),
      actions: [
        Semantics(
          identifier: 'care_fill_cancel',
          child: SaddleButton(
            key: const Key('care_fill_cancel'),
            variant: SaddleButtonVariant.ghost,
            label: LocaleKeys.common_words_cancel.tr(),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        Semantics(
          identifier: 'care_fill_save',
          child: SaddleButton(
            key: const Key('care_fill_save'),
            label: LocaleKeys.common_words_save.tr(),
            onPressed: _submit,
          ),
        ),
      ],
    );
  }
}
