import 'package:injectable/injectable.dart';

import '../entities/cluster_control_info.dart';
import '../services/cluster_control.dart';

@lazySingleton
class WatchClusterControlUseCase {
  const WatchClusterControlUseCase({required IClusterControl control})
    : _control = control;

  final IClusterControl _control;

  Stream<ClusterControlInfo> call() => _control.watch();
}
