import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_profile.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_specs.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_model.dart';
import '../enums/vehicle_profile_date_field.dart';
import '../enums/vehicle_profile_form_field.dart';
import '../enums/vehicle_series_content.dart';
import '../formatters/vehicle_profile_format.dart';

class VehicleProfileFormController extends ChangeNotifier {
  VehicleProfileFormController({
    required VehicleProfile profile,
    required this.model,
  }) : _base = profile,
       _dates = {
         for (final field in VehicleProfileDateField.values)
           field: field.read(profile: profile),
       } {
    for (final field in VehicleProfileFormField.values) {
      texts[field] = TextEditingController(text: field.read(profile: profile))
        ..addListener(notifyListeners);
      focusNodes[field] = FocusNode()
        ..addListener(() => _focusChanged(field: field));
    }
  }

  final VehicleModel model;
  final Map<VehicleProfileFormField, TextEditingController> texts = {};
  final Map<VehicleProfileFormField, FocusNode> focusNodes = {};

  final VehicleProfile _base;
  final Map<VehicleProfileDateField, DateTime?> _dates;
  final Set<VehicleProfileFormField> _touched = {};
  bool _submitted = false;

  VehicleSpecs get specs => model.specs;

  bool get electric => model.ev || specs.tankLitres == null;

  bool get showsPuc => !model.ev;

  double? get learnedKmpl => _base.learnedKmpl;

  List<VehicleProfileFormField> get fuelFields => electric
      ? const [VehicleProfileFormField.fullRange]
      : const [VehicleProfileFormField.tank, VehicleProfileFormField.kmpl];

  List<VehicleProfileFormField> get visibleFields => [
    VehicleProfileFormField.registration,
    VehicleProfileFormField.purchaseOdometer,
    ...fuelFields,
    VehicleProfileFormField.serviceKm,
    VehicleProfileFormField.serviceMonths,
    VehicleProfileFormField.lastServiceOdometer,
    VehicleProfileFormField.notes,
  ];

  List<VehicleProfileDateField> get visibleDates => [
    VehicleProfileDateField.purchaseDate,
    VehicleProfileDateField.lastServiceDate,
    VehicleProfileDateField.insuranceExpiry,
    if (showsPuc) VehicleProfileDateField.pucExpiry,
  ];

  String textOf({required VehicleProfileFormField field}) => texts[field]!.text;

  DateTime? dateOf({required VehicleProfileDateField field}) => _dates[field];

  void setDate({required VehicleProfileDateField field, DateTime? value}) {
    if (_dates[field] == value) {
      return;
    }
    _dates[field] = value;
    notifyListeners();
  }

  String? errorOf({required VehicleProfileFormField field}) =>
      _submitted || _touched.contains(field)
      ? field.error(text: textOf(field: field))
      : null;

  String? hintOf({required VehicleProfileFormField field}) {
    final value = field.typical(specs: specs);
    if (value == null) {
      return null;
    }
    return LocaleKeys.features_vehicleSettings_profile_typical.tr(
      args: [
        model.series.title,
        field.withUnit(value: VehicleProfileFormat.number(value: value)),
      ],
    );
  }

  List<VehicleProfileFormField> get _typicalTargets => [
    for (final field in [
      ...fuelFields,
      VehicleProfileFormField.serviceKm,
      VehicleProfileFormField.serviceMonths,
    ])
      if (field.typical(specs: specs) != null &&
          textOf(field: field).trim().isEmpty)
        field,
  ];

  bool get canUseTypical => _typicalTargets.isNotEmpty;

  void useTypical() {
    for (final field in _typicalTargets) {
      final value = field.typical(specs: specs)!;
      texts[field]!.text = VehicleProfileFormat.number(value: value);
    }
  }

  bool get isValid => visibleFields.every(
    (field) => field.error(text: textOf(field: field)) == null,
  );

  bool validate() {
    _submitted = true;
    notifyListeners();
    return isValid;
  }

  VehicleProfile toProfile() {
    var profile = _base;
    for (final field in visibleFields) {
      profile = field.write(
        profile: profile,
        text: textOf(field: field),
      );
    }
    for (final field in visibleDates) {
      profile = field.write(profile: profile, value: _dates[field]);
    }
    return profile;
  }

  bool get isDirty => toProfile() != _base;

  void _focusChanged({required VehicleProfileFormField field}) {
    if (!focusNodes[field]!.hasFocus && _touched.add(field)) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    for (final controller in texts.values) {
      controller.dispose();
    }
    for (final node in focusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }
}
