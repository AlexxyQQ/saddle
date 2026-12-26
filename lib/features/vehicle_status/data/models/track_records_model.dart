import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/track_records.dart';

part 'track_records_model.freezed.dart';
part 'track_records_model.g.dart';

@freezed
abstract class TrackRecordsModel with _$TrackRecordsModel {
  const TrackRecordsModel._();

  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
  const factory TrackRecordsModel({
    int? bestLapCs,
    int? bestZeroToSixtyTenths,
    int? topSpeedKmh,
  }) = _TrackRecordsModel;

  factory TrackRecordsModel.fromJson(Map<String, dynamic> json) =>
      _$TrackRecordsModelFromJson(json);

  factory TrackRecordsModel.fromEntity({required TrackRecords records}) =>
      TrackRecordsModel(
        bestLapCs: records.bestLapCs,
        bestZeroToSixtyTenths: records.bestZeroToSixtyTenths,
        topSpeedKmh: records.topSpeedKmh,
      );

  TrackRecords toEntity() => TrackRecords(
    bestLapCs: bestLapCs,
    bestZeroToSixtyTenths: bestZeroToSixtyTenths,
    topSpeedKmh: topSpeedKmh,
  );
}
