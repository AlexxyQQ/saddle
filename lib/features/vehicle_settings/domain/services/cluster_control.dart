import '../../../../core/error/typedef.dart';
import '../entities/cluster_control_info.dart';

abstract interface class IClusterControl {
  ClusterControlInfo get current;

  Stream<ClusterControlInfo> watch();

  ResultFuture<bool> findMe();

  ResultFuture<void> setBrightness({required int level});

  ResultFuture<void> setTurnSignalCutoff({required bool enabled});

  Future<void> dispose();
}
