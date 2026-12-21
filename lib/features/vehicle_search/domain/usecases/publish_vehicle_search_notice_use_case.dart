import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/vehicle_search_notice.dart';
import '../repositories/vehicle_search_repository.dart';

@lazySingleton
class PublishVehicleSearchNoticeUseCase {
  const PublishVehicleSearchNoticeUseCase({
    required IVehicleSearchRepository repository,
  }) : _repository = repository;

  final IVehicleSearchRepository _repository;

  ResultFuture<bool> call({required VehicleSearchNotice notice}) =>
      _repository.publish(notice: notice);
}
