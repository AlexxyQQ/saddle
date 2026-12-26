import 'package:freezed_annotation/freezed_annotation.dart';

import '../entities/nav_route.dart';
import '../entities/place.dart';

part 'start_guidance_params.freezed.dart';

@freezed
abstract class StartGuidanceParams with _$StartGuidanceParams {
  const factory StartGuidanceParams({
    required NavRoute route,
    required Place destination,
  }) = _StartGuidanceParams;
}
