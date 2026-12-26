import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../domain/entities/place.dart';

extension PlaceContent on Place {
  String get title =>
      pinned ? LocaleKeys.features_navigation_pinned.tr() : name;
}
