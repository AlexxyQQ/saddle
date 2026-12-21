import 'package:injectable/injectable.dart';

import '../services/vehicle_search_keeper.dart';

@lazySingleton
class StartVehicleSearchUseCase {
  const StartVehicleSearchUseCase({required IVehicleSearchKeeper keeper})
    : _keeper = keeper;

  final IVehicleSearchKeeper _keeper;

  void call() => _keeper.start();
}
