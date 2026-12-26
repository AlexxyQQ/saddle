import 'package:injectable/injectable.dart';

import '../services/navigation_guidance.dart';

@lazySingleton
class StopGuidanceUseCase {
  const StopGuidanceUseCase({required INavigationGuidance guidance})
    : _guidance = guidance;

  final INavigationGuidance _guidance;

  Future<void> call() => _guidance.stop();
}
