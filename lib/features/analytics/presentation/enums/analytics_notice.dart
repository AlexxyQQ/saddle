import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';

enum AnalyticsNotice {
  exportEmpty;

  String get message => switch (this) {
    AnalyticsNotice.exportEmpty =>
      LocaleKeys.features_analytics_exportEmpty.tr(),
  };
}
