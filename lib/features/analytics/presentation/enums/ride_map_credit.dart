import 'package:url_launcher/url_launcher.dart';

import '../../../../core/services/logger/data/app_logger.dart';

enum RideMapCredit {
  openFreeMap(label: 'OpenFreeMap', url: 'https://openfreemap.org/'),
  openMapTiles(
    label: '\u00a9 OpenMapTiles',
    url: 'https://www.openmaptiles.org/',
  ),
  openStreetMap(
    label: '\u00a9 OpenStreetMap contributors',
    url: 'https://www.openstreetmap.org/copyright',
  );

  const RideMapCredit({required this.label, required this.url});

  final String label;
  final String url;

  Future<void> open() async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Map credit not opened',
        error: error,
        stackTrace: stack,
      );
    }
  }
}
