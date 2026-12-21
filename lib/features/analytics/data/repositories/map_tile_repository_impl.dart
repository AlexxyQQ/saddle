import 'package:injectable/injectable.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/error/guard.dart';
import '../../../../core/error/typedef.dart';
import '../../../../core/services/logger/data/app_logger.dart';
import '../../domain/entities/map_tile_source.dart';
import '../../domain/repositories/map_tile_repository.dart';
import '../data_sources/remote/map_tile_remote_data_source.dart';
import '../data_sources/remote/open_free_map.dart';

@LazySingleton(as: IMapTileRepository)
class MapTileRepositoryImpl implements IMapTileRepository {
  const MapTileRepositoryImpl({required IMapTileRemoteDataSource remote})
    : _remote = remote;

  final IMapTileRemoteDataSource _remote;

  @override
  ResultFuture<MapTileSource> source() => guard(() async {
    try {
      return (await _remote.tileJson()).toEntity();
    } on AppException catch (error, stack) {
      AppLogger.warning(
        'Map tile source unavailable, using the bundled one',
        error: error,
        stackTrace: stack,
      );
      return OpenFreeMap.bundled;
    }
  });
}
