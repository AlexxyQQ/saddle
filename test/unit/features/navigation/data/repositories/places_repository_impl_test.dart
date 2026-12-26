import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/navigation/data/data_sources/local/preferences_places_data_source.dart';
import 'package:saddle/features/navigation/data/repositories/places_repository_impl.dart';
import 'package:saddle/features/navigation/domain/entities/geo_point.dart';
import 'package:saddle/features/navigation/domain/entities/place.dart';
import 'package:saddle/features/navigation/domain/entities/places_book.dart';
import 'package:saddle/features/navigation/domain/enums/saved_place_kind.dart';
import 'package:saddle/features/navigation/domain/params/set_saved_place_params.dart';

import '../../../../../helpers/in_memory_preferences_store.dart';

void main() {
  late InMemoryPreferencesStore prefs;
  late PlacesRepositoryImpl repository;

  Place place(String name, double latitude) => Place(
    name: name,
    detail: 'Kathmandu',
    point: GeoPoint(latitude: latitude, longitude: 85.3),
  );

  setUp(() {
    prefs = InMemoryPreferencesStore();
    repository = PlacesRepositoryImpl(
      local: PreferencesPlacesDataSource(prefs: prefs),
    );
  });

  test('a fresh install has nothing saved and no disclosure', () async {
    final result = await repository.book();
    expect(
      result.getOrElse((_) => throw StateError('failure')),
      const PlacesBook(),
    );
  });

  test('the newest destination goes first and repeats move up', () async {
    await repository.remember(place: place('A', 27.1));
    await repository.remember(place: place('B', 27.2));
    final result = await repository.remember(place: place('A', 27.10001));
    final names = result
        .getOrElse((_) => const PlacesBook())
        .recents
        .map((place) => place.name);
    expect(names, ['A', 'B']);
  });

  test('only the eight latest destinations are kept', () async {
    for (var i = 0; i < 12; i++) {
      await repository.remember(place: place('P$i', 27 + i * 0.01));
    }
    final result = await repository.book();
    final recents = result.getOrElse((_) => const PlacesBook()).recents;
    expect(recents, hasLength(PlacesRepositoryImpl.maxRecents));
    expect(recents.first.name, 'P11');
  });

  test('forgetting removes one recent destination', () async {
    await repository.remember(place: place('A', 27.1));
    await repository.remember(place: place('B', 27.2));
    final result = await repository.forget(place: place('A', 27.1));
    expect(
      result.getOrElse((_) => const PlacesBook()).recents.map((p) => p.name),
      ['B'],
    );
  });

  test('home and work are saved and cleared separately', () async {
    final home = place('Home', 27.1);
    await repository.setSaved(
      params: SetSavedPlaceParams(kind: SavedPlaceKind.home, place: home),
    );
    var result = await repository.setSaved(
      params: SetSavedPlaceParams(
        kind: SavedPlaceKind.work,
        place: place('Work', 27.2),
      ),
    );
    var saved = result.getOrElse((_) => const PlacesBook());
    expect(saved.home, home);
    expect(saved.work?.name, 'Work');
    result = await repository.setSaved(
      params: const SetSavedPlaceParams(kind: SavedPlaceKind.home),
    );
    saved = result.getOrElse((_) => const PlacesBook());
    expect(saved.home, isNull);
    expect(saved.work?.name, 'Work');
  });

  test('places survive a restart', () async {
    await repository.remember(place: place('A', 27.1));
    final again = PlacesRepositoryImpl(
      local: PreferencesPlacesDataSource(prefs: prefs),
    );
    final result = await again.book();
    expect(
      result.getOrElse((_) => const PlacesBook()).recents.single.name,
      'A',
    );
  });

  test('acknowledging the disclosure is remembered', () async {
    final result = await repository.acknowledgeDisclosure();
    expect(result.getOrElse((_) => const PlacesBook()).disclosed, isTrue);
    final again = await repository.book();
    expect(again.getOrElse((_) => const PlacesBook()).disclosed, isTrue);
  });

  test('unreadable saved places read as empty', () async {
    prefs.values[PreferencesPlacesDataSource.placesKey] = '{not json';
    final result = await repository.book();
    expect(
      result.getOrElse((_) => throw StateError('failure')).recents,
      isEmpty,
    );
  });
}
