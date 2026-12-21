import 'package:equatable/equatable.dart';

import '../../../../core/services/vehicle/domain/entities/range_estimate.dart';
import '../../../../core/services/vehicle/domain/enums/range_source.dart';
import '../enums/range_tone.dart';

class RangeReading extends Equatable {
  const RangeReading({required this.km, required this.source, this.fraction});

  factory RangeReading.from({
    required RangeEstimate estimate,
    double? fraction,
  }) => RangeReading(
    km: estimate.km,
    source: estimate.source,
    fraction: fraction?.clamp(0.0, 1.0),
  );

  final int km;
  final RangeSource source;
  final double? fraction;

  bool get isEstimated => source.isEstimated;
  RangeTone get tone => RangeTone.of(km: km);

  @override
  List<Object?> get props => [km, source, fraction];
}
