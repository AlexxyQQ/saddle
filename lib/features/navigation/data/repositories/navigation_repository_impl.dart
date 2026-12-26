import 'package:injectable/injectable.dart';

import '../../../../core/error/guard.dart';
import '../../../../core/error/typedef.dart';
import '../../domain/entities/nav_route.dart';
import '../../domain/entities/place.dart';
import '../../domain/params/plan_route_params.dart';
import '../../domain/params/search_places_params.dart';
import '../../domain/repositories/navigation_repository.dart';
import '../data_sources/remote/place_search_remote_data_source.dart';
import '../data_sources/remote/routing_remote_data_source.dart';

@LazySingleton(as: INavigationRepository)
class NavigationRepositoryImpl implements INavigationRepository {
  const NavigationRepositoryImpl({
    required IRoutingRemoteDataSource routing,
    required IPlaceSearchRemoteDataSource search,
  }) : _routing = routing,
       _search = search;

  final IRoutingRemoteDataSource _routing;
  final IPlaceSearchRemoteDataSource _search;

  @override
  ResultFuture<List<Place>> searchPlaces({
    required SearchPlacesParams params,
  }) => guard(() async {
    final models = await _search.search(
      query: params.query.trim(),
      languageCode: params.languageCode,
    );
    return [for (final model in models) model.toEntity()];
  });

  @override
  ResultFuture<NavRoute> planRoute({required PlanRouteParams params}) => guard(
    () async =>
        (await _routing.route(from: params.from, to: params.to)).toEntity(),
  );
}
