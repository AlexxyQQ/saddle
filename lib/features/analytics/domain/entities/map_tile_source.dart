import 'package:freezed_annotation/freezed_annotation.dart';

part 'map_tile_source.freezed.dart';

@freezed
abstract class MapTileSource with _$MapTileSource {
  const factory MapTileSource({
    required String urlTemplate,
    required int minZoom,
    required int maxZoom,
    @Default(true) bool live,
  }) = _MapTileSource;
}
