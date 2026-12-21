import 'package:injectable/injectable.dart';

import '../entities/vehicle_search_status.dart';
import '../services/vehicle_search_keeper.dart';

@lazySingleton
class WatchVehicleSearchStatusUseCase {
  const WatchVehicleSearchStatusUseCase({required IVehicleSearchKeeper keeper})
    : _keeper = keeper;

  final IVehicleSearchKeeper _keeper;

  Stream<VehicleSearchStatus> call() => _keeper.watch();
}
