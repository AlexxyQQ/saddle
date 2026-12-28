import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../error/app_exception.dart';
import '../../domain/entities/map_tile_source.dart';

part 'map_tile_json_model.freezed.dart';
part 'map_tile_json_model.g.dart';

@freezed
abstract class MapTileJsonModel with _$MapTileJsonModel {
  const factory MapTileJsonModel({
    @Default(<String>[]) List<String> tiles,
    @Default(0) int minzoom,
    @Default(14) int maxzoom,
  }) = _MapTileJsonModel;

  const MapTileJsonModel._();

  factory MapTileJsonModel.fromJson(Map<String, dynamic> json) =>
      _$MapTileJsonModelFromJson(json);

  MapTileSource toEntity() {
    final template = tiles.firstOrNull;
    if (template == null) {
      throw const ParseException(debugMessage: 'TileJSON lists no tiles');
    }
    final uri = Uri.tryParse(template);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        !template.contains('{z}') ||
        !template.contains('{x}') ||
        !template.contains('{y}')) {
      throw const ParseException(debugMessage: 'TileJSON tile URL is invalid');
    }
    if (minzoom < 0 || maxzoom < minzoom) {
      throw const ParseException(
        debugMessage: 'TileJSON zoom range is invalid',
      );
    }
    return MapTileSource(
      urlTemplate: template,
      minZoom: minzoom,
      maxZoom: maxzoom,
    );
  }
}
