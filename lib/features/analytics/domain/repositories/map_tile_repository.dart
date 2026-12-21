import '../../../../core/error/typedef.dart';
import '../entities/map_tile_source.dart';

abstract interface class IMapTileRepository {
  ResultFuture<MapTileSource> source();
}
