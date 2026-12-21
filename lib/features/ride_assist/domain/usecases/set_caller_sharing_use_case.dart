import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../services/caller_sharing.dart';

@lazySingleton
class SetCallerSharingUseCase {
  const SetCallerSharingUseCase({required ICallerSharing sharing})
    : _sharing = sharing;

  final ICallerSharing _sharing;

  ResultFuture<void> call({required bool enabled}) =>
      _sharing.setEnabled(enabled: enabled);
}
