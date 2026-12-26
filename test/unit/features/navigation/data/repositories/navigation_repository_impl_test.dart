import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/navigation/data/data_sources/remote/place_search_remote_data_source.dart';
import 'package:saddle/features/navigation/data/data_sources/remote/routing_remote_data_source.dart';
import 'package:saddle/features/navigation/data/models/place_model.dart';
import 'package:saddle/features/navigation/data/models/valhalla_route_model.dart';
import 'package:saddle/features/navigation/data/repositories/navigation_repository_impl.dart';
import 'package:saddle/features/navigation/domain/entities/geo_point.dart';
import 'package:saddle/features/navigation/domain/params/plan_route_params.dart';
import 'package:saddle/features/navigation/domain/params/search_places_params.dart';

import '../../support/polyline_encoder.dart';

class _Routing extends Mock implements IRoutingRemoteDataSource {}

class _Search extends Mock implements IPlaceSearchRemoteDataSource {}

void main() {
  const from = GeoPoint(latitude: 27.7, longitude: 85.3);
  const to = GeoPoint(latitude: 27.67, longitude: 85.32);
  late _Routing routing;
  late _Search search;
  late NavigationRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(from);
  });

  setUp(() {
    routing = _Routing();
    search = _Search();
    repository = NavigationRepositoryImpl(routing: routing, search: search);
  });

  group('searchPlaces', () {
    const params = SearchPlacesParams(query: '  Patan ', languageCode: 'en');

    test('trims the words and maps places', () async {
      when(() => search.search(query: 'Patan', languageCode: 'en')).thenAnswer(
        (_) async => const [
          PlaceModel(name: 'Patan', latitude: 27.67, longitude: 85.32),
        ],
      );
      final result = await repository.searchPlaces(params: params);
      expect(result.getOrElse((_) => []).single.name, 'Patan');
    });

    test('a network error becomes a failure', () async {
      when(
        () => search.search(
          query: any(named: 'query'),
          languageCode: any(named: 'languageCode'),
        ),
      ).thenThrow(const NetworkException());
      final result = await repository.searchPlaces(params: params);
      expect(result.isLeft(), isTrue);
      result.mapLeft((failure) => expect(failure.type, FailureType.network));
    });
  });

  group('planRoute', () {
    const params = PlanRouteParams(from: from, to: to);

    ValhallaRouteModel model({String? shape}) => ValhallaRouteModel(
      shape: shape ?? PolylineEncoder.encode(points: const [from, to]),
      maneuvers: const [],
      lengthKm: 5,
      timeS: 600,
    );

    test('returns the route', () async {
      when(
        () => routing.route(from: from, to: to),
      ).thenAnswer((_) async => model());
      final result = await repository.planRoute(params: params);
      final route = result.getOrElse((_) => throw StateError('failed'));
      expect(route.distanceM, 5000);
      expect(route.shape, hasLength(2));
    });

    test('an unreadable shape becomes a failure', () async {
      when(
        () => routing.route(from: from, to: to),
      ).thenAnswer((_) async => model(shape: '\u0001'));
      final result = await repository.planRoute(params: params);
      expect(result.isLeft(), isTrue);
    });

    test('a timeout becomes a failure', () async {
      when(
        () => routing.route(from: from, to: to),
      ).thenThrow(const RequestTimeoutException());
      final result = await repository.planRoute(params: params);
      result.mapLeft((failure) => expect(failure.type, FailureType.timeout));
      expect(result.isLeft(), isTrue);
    });
  });
}
