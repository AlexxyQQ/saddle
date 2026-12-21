import 'package:injectable/injectable.dart';

import '../../../../core/error/guard.dart';
import '../../../../core/error/typedef.dart';
import '../../domain/entities/vehicle_search_notice.dart';
import '../../domain/enums/vehicle_search_signal.dart';
import '../../domain/repositories/vehicle_search_repository.dart';
import '../data_sources/local/vehicle_search_local_data_source.dart';
import '../data_sources/remote/vehicle_search_platform_data_source.dart';
import '../models/vehicle_search_notice_model.dart';

@LazySingleton(as: IVehicleSearchRepository)
class VehicleSearchRepositoryImpl implements IVehicleSearchRepository {
  const VehicleSearchRepositoryImpl({
    required IVehicleSearchLocalDataSource local,
    required IVehicleSearchPlatformDataSource platform,
  }) : _local = local,
       _platform = platform;

  final IVehicleSearchLocalDataSource _local;
  final IVehicleSearchPlatformDataSource _platform;

  @override
  Stream<bool> watchEnabled() => _local.watchEnabled().distinct();

  @override
  ResultFuture<void> setEnabled({required bool enabled}) =>
      guard(() => _local.saveEnabled(enabled: enabled));

  @override
  ResultFuture<bool> publish({required VehicleSearchNotice notice}) => guard(
    () => _platform.update(
      notice: VehicleSearchNoticeModel.fromEntity(notice: notice),
    ),
  );

  @override
  ResultFuture<bool> takeStopRequest() => guard(_platform.takeStopRequest);

  @override
  Stream<VehicleSearchSignal> signals() => _platform.signals();
}
