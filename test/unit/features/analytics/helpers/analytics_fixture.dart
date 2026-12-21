import 'package:saddle/features/analytics/domain/entities/ride_record.dart';
import 'package:saddle/features/analytics/domain/entities/ride_sample.dart';
import 'package:saddle/features/analytics/domain/entities/ride_turn.dart';
import 'package:saddle/features/analytics/domain/helpers/ride_math.dart';
import 'package:saddle/features/analytics/domain/helpers/ride_zone.dart';
import 'package:saddle/features/analytics/domain/params/save_ride_params.dart';

abstract final class AnalyticsFixture {
  static const samples = [
    RideSample(t: 1000, speedKmh: 36),
    RideSample(t: 6000, speedKmh: 36),
  ];
  static const turns = [
    RideTurn(
      t: 1000,
      instruction: 'Left',
      maneuver: 'left',
      distanceToTurnM: 50,
      distanceLeftM: 90,
    ),
  ];
  static SaveRideParams get params => SaveRideParams(
    summary: RideMath.summarize(samples: samples, zone: RideZone.universal)!,
    samples: samples,
    turns: turns,
    demo: false,
    fromPlace: 'Home',
    toPlace: 'Office',
  );
  static RideRecord get ride =>
      RideRecord(id: 1, demo: false, summary: params.summary, name: 'Commute');
}
