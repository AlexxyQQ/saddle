import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../services/cluster_control.dart';

@lazySingleton
class SetTurnSignalCutoffUseCase {
  const SetTurnSignalCutoffUseCase({required IClusterControl control})
    : _control = control;

  final IClusterControl _control;

  ResultFuture<void> call({required bool enabled}) =>
      _control.setTurnSignalCutoff(enabled: enabled);
}
