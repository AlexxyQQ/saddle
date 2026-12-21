import '../../../domain/enums/vehicle_search_signal.dart';
import '../../models/vehicle_search_notice_model.dart';

abstract interface class IVehicleSearchPlatformDataSource {
  Future<bool> update({required VehicleSearchNoticeModel notice});

  Future<bool> takeStopRequest();

  Stream<VehicleSearchSignal> signals();

  Future<void> dispose();
}
