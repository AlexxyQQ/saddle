import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/failure_text.dart';
import '../../domain/entities/chart_point.dart';
import '../../domain/entities/ride_detail.dart';
import '../../domain/entities/ride_record.dart';
import '../../domain/helpers/ride_math.dart';
import '../enums/ride_detail_status.dart';

part 'ride_detail_state.freezed.dart';

@freezed
abstract class RideDetailState with _$RideDetailState {
  const RideDetailState._();

  const factory RideDetailState({
    @Default(RideDetailStatus.loading) RideDetailStatus status,
    @Default(0) int id,
    RideDetail? detail,
    Failure? failure,
    @Default('en_GB') String locale,
  }) = _RideDetailState;

  static const int chartPoints = 160;

  String? get errorText => failure?.displayText;

  RideRecord? get record => detail?.record;

  List<double> get speedMinutes => [
    for (final seconds in record?.summary.speedBandS ?? <int>[]) seconds / 60,
  ];

  List<double> get rpmMinutes =>
      RideMath.rpmBandMinutes(samples: detail?.samples ?? const []);

  List<double> get economyBands =>
      RideMath.economyBySpeedBand(samples: detail?.samples ?? const []);

  List<ChartPoint> get speedPoints {
    final samples = detail?.samples ?? const [];
    return RideMath.downsample(
      points: RideMath.speedSeries(samples: samples),
      maxPoints: chartPoints,
    );
  }
}
