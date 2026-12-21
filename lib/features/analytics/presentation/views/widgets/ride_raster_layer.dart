import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../enums/ride_basemap.dart';

class RideRasterLayer extends StatelessWidget {
  const RideRasterLayer({required this.basemap, super.key});

  static const String urlTemplate =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String userAgentPackageName = 'com.aayushpandey.saddle';

  final RideBasemap basemap;

  @override
  Widget build(BuildContext context) => TileLayer(
    urlTemplate: urlTemplate,
    userAgentPackageName: userAgentPackageName,
    evictErrorTileStrategy: EvictErrorTileStrategy.notVisible,
    tileBuilder: basemap.dark ? darkModeTileBuilder : null,
  );
}
