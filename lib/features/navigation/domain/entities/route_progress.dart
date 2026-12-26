import 'package:freezed_annotation/freezed_annotation.dart';

part 'route_progress.freezed.dart';

@freezed
abstract class RouteProgress with _$RouteProgress {
  const factory RouteProgress({
    required int segment,
    required double alongM,
    required double lateralM,
    required double remainingM,
  }) = _RouteProgress;
}
