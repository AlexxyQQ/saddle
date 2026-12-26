import 'package:freezed_annotation/freezed_annotation.dart';

part 'lap_record.freezed.dart';

@freezed
abstract class LapRecord with _$LapRecord {
  const LapRecord._();

  const factory LapRecord({required int number, required int timeCs}) =
      _LapRecord;

  Duration get time => Duration(milliseconds: timeCs * 10);
}
