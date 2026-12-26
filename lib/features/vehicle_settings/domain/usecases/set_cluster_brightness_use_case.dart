import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../services/cluster_control.dart';

@lazySingleton
class SetClusterBrightnessUseCase {
  const SetClusterBrightnessUseCase({required IClusterControl control})
    : _control = control;

  final IClusterControl _control;

  ResultFuture<void> call({required int level}) =>
      _control.setBrightness(level: level);
}
