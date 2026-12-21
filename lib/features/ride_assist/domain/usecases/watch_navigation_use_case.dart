import 'package:injectable/injectable.dart';

import '../../../../core/services/vehicle/domain/entities/nav_step.dart';
import '../services/navigation_session.dart';

@lazySingleton
class WatchNavigationUseCase {
  const WatchNavigationUseCase({required INavigationSession session})
    : _session = session;

  final INavigationSession _session;

  Stream<NavStep?> call() => _session.watch();
}
