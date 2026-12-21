import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/analytics/data/data_sources/remote/map_tile_remote_data_source.dart';
import 'package:saddle/features/analytics/data/data_sources/remote/open_free_map.dart';
import 'package:saddle/features/analytics/data/models/map_tile_json_model.dart';
import 'package:saddle/features/analytics/data/repositories/map_tile_repository_impl.dart';
import 'package:saddle/features/analytics/domain/entities/map_tile_source.dart';

class _Remote extends Mock implements IMapTileRemoteDataSource {}

void main() {
  late _Remote remote;
  late MapTileRepositoryImpl repository;

  setUp(() {
    remote = _Remote();
    repository = MapTileRepositoryImpl(remote: remote);
  });

  test('reads the current tiles from the TileJSON', () async {
    when(() => remote.tileJson()).thenAnswer(
      (_) async => MapTileJsonModel.fromJson(const {
        'tiles': ['https://tiles.test/now/{z}/{x}/{y}.pbf'],
        'minzoom': 1,
        'maxzoom': 13,
      }),
    );

    expect(
      await repository.source(),
      const Right<Failure, MapTileSource>(
        MapTileSource(
          urlTemplate: 'https://tiles.test/now/{z}/{x}/{y}.pbf',
          minZoom: 1,
          maxZoom: 13,
        ),
      ),
    );
  });

  test('uses the bundled tiles when the TileJSON is unreachable', () async {
    when(() => remote.tileJson()).thenThrow(const NetworkException());

    expect(
      await repository.source(),
      const Right<Failure, MapTileSource>(OpenFreeMap.bundled),
    );
  });

  test('uses the bundled tiles when the TileJSON lists none', () async {
    when(
      () => remote.tileJson(),
    ).thenAnswer((_) async => const MapTileJsonModel());

    expect(
      await repository.source(),
      const Right<Failure, MapTileSource>(OpenFreeMap.bundled),
    );
    expect(OpenFreeMap.bundled.live, isFalse);
  });
}
