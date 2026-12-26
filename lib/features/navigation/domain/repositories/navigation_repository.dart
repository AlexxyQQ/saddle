import '../../../../core/error/typedef.dart';
import '../entities/nav_route.dart';
import '../entities/place.dart';
import '../params/plan_route_params.dart';
import '../params/search_places_params.dart';

abstract interface class INavigationRepository {
  ResultFuture<List<Place>> searchPlaces({required SearchPlacesParams params});

  ResultFuture<NavRoute> planRoute({required PlanRouteParams params});
}
