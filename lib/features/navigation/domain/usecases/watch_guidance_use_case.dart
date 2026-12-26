import 'package:injectable/injectable.dart';

import '../entities/guidance_snapshot.dart';
import '../services/navigation_guidance.dart';

@lazySingleton
class WatchGuidanceUseCase {
  const WatchGuidanceUseCase({required INavigationGuidance guidance})
    : _guidance = guidance;

  final INavigationGuidance _guidance;

  Stream<GuidanceSnapshot> call() => _guidance.watch();
}
