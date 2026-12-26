import 'package:freezed_annotation/freezed_annotation.dart';

part 'track_records.freezed.dart';

@freezed
abstract class TrackRecords with _$TrackRecords {
  const TrackRecords._();

  const factory TrackRecords({
    int? bestLapCs,
    int? bestZeroToSixtyTenths,
    int? topSpeedKmh,
  }) = _TrackRecords;

  bool get isEmpty =>
      bestLapCs == null && bestZeroToSixtyTenths == null && topSpeedKmh == null;

  TrackRecords improve({int? lapCs, int? zeroToSixtyTenths, int? speedKmh}) =>
      TrackRecords(
        bestLapCs: _lower(current: bestLapCs, candidate: lapCs),
        bestZeroToSixtyTenths: _lower(
          current: bestZeroToSixtyTenths,
          candidate: zeroToSixtyTenths,
        ),
        topSpeedKmh: _higher(current: topSpeedKmh, candidate: speedKmh),
      );

  static int? _lower({required int? current, required int? candidate}) {
    if (candidate == null || candidate <= 0) {
      return current;
    }
    return current == null || candidate < current ? candidate : current;
  }

  static int? _higher({required int? current, required int? candidate}) {
    if (candidate == null || candidate <= 0) {
      return current;
    }
    return current == null || candidate > current ? candidate : current;
  }
}
