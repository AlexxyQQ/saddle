import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';
import 'package:vector_tile_renderer/vector_tile_renderer.dart';

import '../enums/ride_basemap.dart';

class RideMapStyle {
  const RideMapStyle({required this.theme, required this.sprites});

  static const String sourceId = 'openmaptiles';

  final Theme theme;
  final SpriteStyle sprites;

  static Future<RideMapStyle> load({
    required RideBasemap basemap,
    required AssetBundle bundle,
  }) async {
    final style = await _json(bundle: bundle, path: basemap.style);
    final index = await _json(bundle: bundle, path: basemap.spriteIndex);
    final atlas = await bundle.load(basemap.spriteAtlas);
    return RideMapStyle(
      theme: ThemeReader().read(style),
      sprites: SpriteStyle(
        atlasProvider: () async => Uint8List.sublistView(atlas),
        index: SpriteIndexReader().read(index),
      ),
    );
  }

  static Future<Map<String, dynamic>> _json({
    required AssetBundle bundle,
    required String path,
  }) async => jsonDecode(await bundle.loadString(path)) as Map<String, dynamic>;
}
