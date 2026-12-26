import 'package:injectable/injectable.dart';

import '../params/start_guidance_params.dart';
import '../services/navigation_guidance.dart';

@lazySingleton
class StartGuidanceUseCase {
  const StartGuidanceUseCase({required INavigationGuidance guidance})
    : _guidance = guidance;

  final INavigationGuidance _guidance;

  Future<void> call({required StartGuidanceParams params}) =>
      _guidance.start(params: params);
}
