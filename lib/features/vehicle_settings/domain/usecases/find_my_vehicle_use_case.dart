import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../services/cluster_control.dart';

@lazySingleton
class FindMyVehicleUseCase {
  const FindMyVehicleUseCase({required IClusterControl control})
    : _control = control;

  final IClusterControl _control;

  ResultFuture<bool> call() => _control.findMe();
}
