import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/ride_detail.dart';
import '../repositories/ride_repository.dart';

@lazySingleton
class GetRideDetailUseCase {
  const GetRideDetailUseCase({required IRideRepository repository})
    : _repository = repository;

  final IRideRepository _repository;

  ResultFuture<RideDetail> call({required int id}) =>
      _repository.detail(id: id);
}
