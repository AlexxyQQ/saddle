import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/nav_route.dart';
import '../params/plan_route_params.dart';
import '../repositories/navigation_repository.dart';

@lazySingleton
class PlanRouteUseCase {
  const PlanRouteUseCase({required INavigationRepository repository})
    : _repository = repository;

  final INavigationRepository _repository;

  ResultFuture<NavRoute> call({required PlanRouteParams params}) =>
      _repository.planRoute(params: params);
}
