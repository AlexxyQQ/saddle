import 'package:injectable/injectable.dart';

import '../../../../core/error/guard.dart';
import '../../../../core/error/typedef.dart';
import '../../domain/entities/place.dart';
import '../../domain/entities/places_book.dart';
import '../../domain/enums/saved_place_kind.dart';
import '../../domain/params/set_saved_place_params.dart';
import '../../domain/repositories/places_repository.dart';
import '../data_sources/local/places_local_data_source.dart';

@LazySingleton(as: IPlacesRepository)
class PlacesRepositoryImpl implements IPlacesRepository {
  const PlacesRepositoryImpl({required IPlacesLocalDataSource local})
    : _local = local;

  static const int maxRecents = 8;
  static const double sameSpotDegrees = 0.0001;

  final IPlacesLocalDataSource _local;

  @override
  ResultFuture<PlacesBook> book() => guard(() async => _local.read());

  @override
  ResultFuture<PlacesBook> remember({required Place place}) => _update(
    (book) => book.copyWith(
      recents: [
        place,
        ...book.recents.where((item) => !_sameSpot(item, place)),
      ].take(maxRecents).toList(),
    ),
  );

  @override
  ResultFuture<PlacesBook> forget({required Place place}) => _update(
    (book) => book.copyWith(
      recents: [
        for (final item in book.recents)
          if (!_sameSpot(item, place)) item,
      ],
    ),
  );

  @override
  ResultFuture<PlacesBook> setSaved({required SetSavedPlaceParams params}) =>
      _update(
        (book) => switch (params.kind) {
          SavedPlaceKind.home => book.copyWith(home: params.place),
          SavedPlaceKind.work => book.copyWith(work: params.place),
        },
      );

  @override
  ResultFuture<PlacesBook> acknowledgeDisclosure() => guard(() async {
    await _local.markDisclosed();
    return _local.read();
  });

  ResultFuture<PlacesBook> _update(
    PlacesBook Function(PlacesBook book) change,
  ) => guard(() async {
    final next = change(_local.read());
    await _local.write(book: next);
    return _local.read();
  });

  bool _sameSpot(Place a, Place b) =>
      (a.point.latitude - b.point.latitude).abs() < sameSpotDegrees &&
      (a.point.longitude - b.point.longitude).abs() < sameSpotDegrees;
}
