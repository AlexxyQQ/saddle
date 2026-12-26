import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/services/logger/data/app_logger.dart';

enum NavigationCredit {
  photon(label: 'Photon', url: 'https://photon.komoot.io/'),
  valhalla(label: 'Valhalla', url: 'https://valhalla.openstreetmap.de/'),
  openStreetMap(
    label: '\u00a9 OpenStreetMap contributors',
    url: 'https://www.openstreetmap.org/copyright',
  ),
  fixTheMap(label: null, url: 'https://www.openstreetmap.org/fixthemap');

  const NavigationCredit({required this.label, required this.url});

  final String? label;
  final String url;

  String get text =>
      label ?? LocaleKeys.features_navigation_credits_fixMap.tr();

  Future<void> open() async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Navigation credit not opened',
        error: error,
        stackTrace: stack,
      );
    }
  }
}
