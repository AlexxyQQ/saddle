import '../../models/map_tile_json_model.dart';

abstract interface class IMapTileRemoteDataSource {
  Future<MapTileJsonModel> tileJson();
}
