import 'package:injectable/injectable.dart';

import '../enums/caller_sharing_status.dart';
import '../services/caller_sharing.dart';

@lazySingleton
class WatchCallerSharingUseCase {
  const WatchCallerSharingUseCase({required ICallerSharing sharing})
    : _sharing = sharing;

  final ICallerSharing _sharing;

  Stream<CallerSharingStatus> call() => _sharing.watch();
}
