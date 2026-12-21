import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_profile.dart';
import '../repositories/garage_repository.dart';

@lazySingleton
class UpdateBikeProfileUseCase {
  const UpdateBikeProfileUseCase({required IGarageRepository repository})
    : _repository = repository;

  final IGarageRepository _repository;

  ResultFuture<void> call({
    required String address,
    required VehicleProfile profile,
  }) => _repository.updateProfile(address: address, profile: profile);
}
