import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../domain/enums/care_item.dart';

extension CareItemContent on CareItem {
  String get title => switch (this) {
    CareItem.engineOil => LocaleKeys.features_care_items_engineOil.tr(),
    CareItem.airFilter => LocaleKeys.features_care_items_airFilter.tr(),
    CareItem.brakes => LocaleKeys.features_care_items_brakes.tr(),
    CareItem.sparkPlug => LocaleKeys.features_care_items_sparkPlug.tr(),
    CareItem.insurance => LocaleKeys.features_care_items_insurance.tr(),
    CareItem.puc => LocaleKeys.features_care_items_puc.tr(),
  };

  IconData get icon => switch (this) {
    CareItem.engineOil => Icons.oil_barrel_outlined,
    CareItem.airFilter => Icons.air,
    CareItem.brakes => Icons.album_outlined,
    CareItem.sparkPlug => Icons.bolt_outlined,
    CareItem.insurance => Icons.verified_user_outlined,
    CareItem.puc => Icons.eco_outlined,
  };
}
