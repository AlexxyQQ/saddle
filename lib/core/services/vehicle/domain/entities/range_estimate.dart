import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/range_source.dart';

part 'range_estimate.freezed.dart';

@freezed
abstract class RangeEstimate with _$RangeEstimate {
  const RangeEstimate._();

  const factory RangeEstimate({required int km, required RangeSource source}) =
      _RangeEstimate;

  bool get isEstimated => source.isEstimated;
}
