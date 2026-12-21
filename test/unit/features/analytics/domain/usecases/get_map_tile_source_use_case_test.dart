import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/analytics/domain/entities/map_tile_source.dart';
import 'package:saddle/features/analytics/domain/repositories/map_tile_repository.dart';
import 'package:saddle/features/analytics/domain/usecases/get_map_tile_source_use_case.dart';

class _Repository extends Mock implements IMapTileRepository {}

void main() {
  test('forwards to the repository', () async {
    const source = MapTileSource(urlTemplate: 'url', minZoom: 0, maxZoom: 14);
    final repository = _Repository();
    when(repository.source).thenAnswer((_) async => const Right(source));

    final result = await GetMapTileSourceUseCase(repository: repository)();

    expect(result, const Right<Failure, MapTileSource>(source));
    verify(repository.source).called(1);
  });
}
