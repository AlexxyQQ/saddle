import 'package:freezed_annotation/freezed_annotation.dart';

import 'ride_summary.dart';

part 'ride_record.freezed.dart';

@freezed
abstract class RideRecord with _$RideRecord {
  const factory RideRecord({
    required int id,
    required bool demo,
    required RideSummary summary,
    String? bike,
    String? name,
    @Default(false) bool starred,
    String? fromPlace,
    String? toPlace,
    @Default(false) bool unconnected,
  }) = _RideRecord;
}
