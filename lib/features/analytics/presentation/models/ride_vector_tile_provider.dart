import 'package:flutter/foundation.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';

class RideVectorTileProvider extends VectorTileProvider {
  RideVectorTileProvider({
    required VectorTileProvider tiles,
    required VoidCallback onFailed,
  }) : _tiles = tiles,
       _onFailed = onFailed;

  static const Duration timeout = Duration(seconds: 12);

  final VectorTileProvider _tiles;
  final VoidCallback _onFailed;

  @override
  int get maximumZoom => _tiles.maximumZoom;

  @override
  int get minimumZoom => _tiles.minimumZoom;

  @override
  TileOffset get tileOffset => _tiles.tileOffset;

  @override
  Future<Uint8List> provide(TileIdentity tile) async {
    try {
      return await _tiles.provide(tile).timeout(timeout);
    } on Object catch (error) {
      _onFailed();
      throw ProviderException(
        message: error is ProviderException
            ? 'Map tile $tile failed: HTTP ${error.statusCode}'
            : 'Map tile $tile failed: ${error.runtimeType}',
        retryable: Retryable.none,
      );
    }
  }
}
