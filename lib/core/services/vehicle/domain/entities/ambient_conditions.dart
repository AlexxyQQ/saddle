import 'package:freezed_annotation/freezed_annotation.dart';

part 'ambient_conditions.freezed.dart';

@freezed
abstract class AmbientConditions with _$AmbientConditions {
  const factory AmbientConditions({
    int? temperatureC,
    String? description,
    int? aqi,
    String? place,
  }) = _AmbientConditions;
}
