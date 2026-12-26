import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';

import '../../../../services/logger/data/app_logger.dart';
import '../../../../services/map/domain/entities/map_tile_source.dart';
import '../../enums/ride_basemap.dart';
import '../../models/ride_map_cache.dart';
import '../../models/ride_map_style.dart';
import '../../models/ride_map_viewport.dart';
import '../../models/ride_vector_tile_provider.dart';

class RideVectorLayer extends StatefulWidget {
  const RideVectorLayer({
    required this.basemap,
    required this.source,
    required this.onFailed,
    super.key,
  });

  final RideBasemap basemap;
  final MapTileSource source;
  final VoidCallback onFailed;

  @override
  State<RideVectorLayer> createState() => _RideVectorLayerState();
}

class _RideVectorLayerState extends State<RideVectorLayer> {
  late final TileProviders _providers = TileProviders({
    RideMapStyle.sourceId: RideVectorTileProvider(
      tiles: NetworkVectorTileProvider(
        urlTemplate: widget.source.urlTemplate,
        minimumZoom: widget.source.minZoom,
        maximumZoom: widget.source.maxZoom,
      ),
      onFailed: _failed,
    ),
  });
  RideMapStyle? _style;

  void _failed() {
    if (mounted) {
      widget.onFailed();
    }
  }

  Future<void> _load() async {
    try {
      await RideMapCache.ensureWritable();
      final style = await RideMapStyle.load(
        basemap: widget.basemap,
        bundle: rootBundle,
      );
      if (mounted) {
        setState(() => _style = style);
      }
    } on Object catch (error, stack) {
      AppLogger.error('Ride map failed', error: error, stackTrace: stack);
      _failed();
    }
  }

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final style = _style;
    return style == null
        ? const SizedBox.shrink()
        : VectorTileLayer(
            theme: style.theme,
            sprites: style.sprites,
            tileProviders: _providers,
            maximumZoom: RideMapViewport.maxZoom,
          );
  }
}
