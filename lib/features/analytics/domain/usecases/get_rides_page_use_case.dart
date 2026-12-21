import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../../../../core/generic/domain/entities/page.dart';
import '../entities/ride_record.dart';
import '../params/ride_filter.dart';
import '../repositories/ride_repository.dart';

@lazySingleton
class GetRidesPageUseCase {
  const GetRidesPageUseCase({required IRideRepository repository})
    : _repository = repository;

  final IRideRepository _repository;

  ResultFuture<PageResult<RideRecord>> call({
    required PageRequest page,
    required RideFilter filter,
  }) => _repository.page(page: page, filter: filter);
}
