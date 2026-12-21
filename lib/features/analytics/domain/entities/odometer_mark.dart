import 'package:freezed_annotation/freezed_annotation.dart';

part 'odometer_mark.freezed.dart';

@freezed
abstract class OdometerMark with _$OdometerMark {
  const OdometerMark._();

  const factory OdometerMark({
    required String bike,
    required int odometerTenths,
    required int t,
  }) = _OdometerMark;

  int get wholeKm => odometerTenths ~/ 10;
}
