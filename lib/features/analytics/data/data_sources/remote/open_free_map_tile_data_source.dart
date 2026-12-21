import 'package:injectable/injectable.dart';

import '../../../../../core/network/api_client.dart';
import '../../models/map_tile_json_model.dart';
import 'map_tile_remote_data_source.dart';
import 'open_free_map.dart';

@LazySingleton(as: IMapTileRemoteDataSource)
class OpenFreeMapTileDataSource implements IMapTileRemoteDataSource {
  const OpenFreeMapTileDataSource({
    @Named(OpenFreeMap.client) required IApiClient client,
  }) : _client = client;

  final IApiClient _client;

  @override
  Future<MapTileJsonModel> tileJson() => _client.get(
    OpenFreeMap.tileJsonUrl,
    decode: (json) => MapTileJsonModel.fromJson(Decoders.object(json)),
  );
}
