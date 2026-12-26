import '../../../domain/entities/map_tile_source.dart';

abstract final class OpenFreeMap {
  static const String client = 'openFreeMapClient';
  static const String tileJsonUrl = 'https://tiles.openfreemap.org/planet';
  static const Duration timeout = Duration(seconds: 8);

  static const MapTileSource bundled = MapTileSource(
    urlTemplate:
        'https://tiles.openfreemap.org/planet/20261214_190122_pt/{z}/{x}/{y}.pbf',
    minZoom: 0,
    maxZoom: 14,
    live: false,
  );
}
