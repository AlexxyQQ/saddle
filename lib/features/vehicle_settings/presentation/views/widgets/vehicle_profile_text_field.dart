import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../enums/vehicle_profile_form_field.dart';
import '../../forms/upper_case_text_formatter.dart';
import '../../forms/vehicle_profile_form_controller.dart';

class VehicleProfileTextField extends StatelessWidget {
  const VehicleProfileTextField({
    required this.form,
    required this.field,
    super.key,
  });

  final VehicleProfileFormController form;
  final VehicleProfileFormField field;

  @override
  Widget build(BuildContext context) {
    final multiline = field == VehicleProfileFormField.notes;
    final registration = field == VehicleProfileFormField.registration;
    return ListenableBuilder(
      listenable: form,
      builder: (context, _) => Semantics(
        identifier: field.id,
        child: TextFormField(
          key: Key(field.id),
          controller: form.texts[field],
          focusNode: form.focusNodes[field],
          maxLength: field.maxLength,
          minLines: multiline ? 3 : 1,
          maxLines: multiline ? 6 : 1,
          textCapitalization: registration
              ? TextCapitalization.characters
              : TextCapitalization.sentences,
          textInputAction: multiline
              ? TextInputAction.newline
              : TextInputAction.next,
          keyboardType: multiline
              ? TextInputType.multiline
              : field.numeric
              ? TextInputType.numberWithOptions(decimal: field.decimal)
              : TextInputType.text,
          inputFormatters: [
            if (registration) ...[
              FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9 \-]')),
              const UpperCaseTextFormatter(),
            ] else if (field.numeric && field.decimal)
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
            else if (field.numeric)
              FilteringTextInputFormatter.digitsOnly,
          ],
          scrollPadding: const EdgeInsets.only(bottom: 120),
          decoration: InputDecoration(
            labelText: field.label,
            hintText: form.hintOf(field: field),
            errorText: form.errorOf(field: field),
            floatingLabelBehavior: FloatingLabelBehavior.always,
            counterText: multiline ? null : '',
          ),
        ),
      ),
    );
  }
}
