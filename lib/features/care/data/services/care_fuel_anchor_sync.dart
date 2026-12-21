import 'package:injectable/injectable.dart';

import '../../../../core/services/vehicle/domain/entities/fuel_anchor.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_profile.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import '../../../../core/services/vehicle/domain/garage_store.dart';
import '../../../../core/services/vehicle/domain/range_estimator.dart';
import '../../../../core/services/vehicle/domain/vehicle_link.dart';
import '../../domain/helpers/care_math.dart';
import '../data_sources/local/care_local_data_source.dart';

@lazySingleton
class CareFuelAnchorSync {
  const CareFuelAnchorSync({
    required ICareLocalDataSource local,
    required IGarageStore garage,
    required IVehicleLink link,
  }) : _local = local,
       _garage = garage,
       _link = link;

  final ICareLocalDataSource _local;
  final IGarageStore _garage;
  final IVehicleLink _link;

  Future<void> around({
    required String bike,
    required Future<void> Function() change,
  }) async {
    final before = await _derive(bike: bike);
    await change();
    final after = await _derive(bike: bike);
    if (after == before) {
      return;
    }
    await _garage.setFuelAnchor(
      address: bike,
      odometerTenths: after?.odometerTenths,
      litres: after?.litres,
    );
  }

  Future<FuelAnchor?> _derive({required String bike}) async {
    final fills = await _local.watchFills(bike: bike).first;
    final stored = _garage.current.bikes
        .where((entry) => entry.address == bike)
        .firstOrNull;
    final model = stored?.model ?? _link.currentModel;
    if (!model.capabilities.fuel) {
      return null;
    }
    final profile = stored?.profile ?? const VehicleProfile();
    final (kmpl, _) = RangeEstimator.economy(
      telemetry: const VehicleTelemetry(),
      model: model,
      profile: profile,
    );
    return CareMath.fuelAnchor(
      fills: fills,
      tankLitres: RangeEstimator.tankLitres(model: model, profile: profile),
      kmpl: kmpl,
    );
  }
}
