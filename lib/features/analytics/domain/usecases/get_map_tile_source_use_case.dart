import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/map_tile_source.dart';
import '../repositories/map_tile_repository.dart';

@lazySingleton
class GetMapTileSourceUseCase {
  const GetMapTileSourceUseCase({required IMapTileRepository repository})
    : _repository = repository;

  final IMapTileRepository _repository;

  ResultFuture<MapTileSource> call() => _repository.source();
}
