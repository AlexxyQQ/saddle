import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/services/map/data/models/map_tile_json_model.dart';

void main() {
  const valid = 'https://tiles.test/now/{z}/{x}/{y}.pbf';

  MapTileJsonModel model({
    List<String> tiles = const [valid],
    int minzoom = 0,
    int maxzoom = 14,
  }) => MapTileJsonModel(tiles: tiles, minzoom: minzoom, maxzoom: maxzoom);

  test('accepts an https template with every placeholder', () {
    final source = model(minzoom: 1, maxzoom: 13).toEntity();
    expect(source.urlTemplate, valid);
    expect(source.minZoom, 1);
    expect(source.maxZoom, 13);
  });

  test('rejects a template that is not https', () {
    for (final template in [
      'http://tiles.test/{z}/{x}/{y}.pbf',
      'file:///tiles/{z}/{x}/{y}.pbf',
      '//tiles.test/{z}/{x}/{y}.pbf',
      'https:///{z}/{x}/{y}.pbf',
    ]) {
      expect(
        () => model(tiles: [template]).toEntity(),
        throwsA(isA<ParseException>()),
        reason: template,
      );
    }
  });

  test('rejects a template missing a placeholder', () {
    for (final template in [
      'https://tiles.test/{x}/{y}.pbf',
      'https://tiles.test/{z}/{y}.pbf',
      'https://tiles.test/{z}/{x}.pbf',
    ]) {
      expect(
        () => model(tiles: [template]).toEntity(),
        throwsA(isA<ParseException>()),
        reason: template,
      );
    }
  });

  test('rejects negative or inverted zoom levels', () {
    expect(() => model(minzoom: -1).toEntity(), throwsA(isA<ParseException>()));
    expect(
      () => model(minzoom: 5, maxzoom: 4).toEntity(),
      throwsA(isA<ParseException>()),
    );
  });
}
