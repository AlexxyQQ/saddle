import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../domain/entities/place.dart';
import '../../domain/enums/saved_place_kind.dart';
import '../bloc/navigation_event.dart';

enum NavigationPlaceAction {
  setHome,
  setWork,
  forget,
  removeSaved;

  String get label => switch (this) {
    setHome => LocaleKeys.features_navigation_setHome.tr(),
    setWork => LocaleKeys.features_navigation_setWork.tr(),
    forget => LocaleKeys.features_navigation_forget.tr(),
    removeSaved => LocaleKeys.features_navigation_removeSaved.tr(),
  };

  NavigationEvent? eventFor({required Place place}) => switch (this) {
    setHome => NavigationSavedChanged(kind: SavedPlaceKind.home, place: place),
    setWork => NavigationSavedChanged(kind: SavedPlaceKind.work, place: place),
    forget => NavigationPlaceForgotten(place),
    removeSaved => null,
  };
}
