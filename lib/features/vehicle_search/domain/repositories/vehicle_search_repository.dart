import '../../../../core/error/typedef.dart';
import '../entities/vehicle_search_notice.dart';
import '../enums/vehicle_search_signal.dart';

abstract interface class IVehicleSearchRepository {
  Stream<bool> watchEnabled();

  ResultFuture<void> setEnabled({required bool enabled});

  ResultFuture<bool> publish({required VehicleSearchNotice notice});

  ResultFuture<bool> takeStopRequest();

  Stream<VehicleSearchSignal> signals();
}
