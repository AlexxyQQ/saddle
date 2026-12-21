import 'package:equatable/equatable.dart';

import 'range_reading.dart';

class RangeSmoother extends Equatable {
  const RangeSmoother({this.shown, this.pending, this.pendingSince});

  static const Duration hold = Duration(milliseconds: 1500);
  static const int clusterDeadbandKm = 1;
  static const int estimateDeadbandKm = 1;

  final RangeReading? shown;
  final RangeReading? pending;
  final DateTime? pendingSince;

  bool get settling => pending != null;

  static int deadbandKm({required RangeReading reading}) =>
      reading.isEstimated ? estimateDeadbandKm : clusterDeadbandKm;

  bool _same({required RangeReading a, required RangeReading b}) =>
      a.source == b.source && (a.km - b.km).abs() < deadbandKm(reading: b);

  RangeSmoother feed({
    required RangeReading? next,
    required DateTime now,
    Duration hold = RangeSmoother.hold,
  }) {
    final current = shown;
    if (next == null) {
      return const RangeSmoother();
    }
    if (current == null) {
      return RangeSmoother(shown: next);
    }
    if (_same(a: next, b: current)) {
      return RangeSmoother(
        shown: current.fraction == null && next.fraction != null
            ? RangeReading(
                km: current.km,
                source: current.source,
                fraction: next.fraction,
              )
            : current,
      );
    }
    final waiting = pending;
    final since = pendingSince;
    if (waiting != null && since != null && _same(a: next, b: waiting)) {
      return now.difference(since) >= hold ? RangeSmoother(shown: next) : this;
    }
    return RangeSmoother(shown: current, pending: next, pendingSince: now);
  }

  RangeSmoother settle() {
    final waiting = pending;
    return waiting == null ? this : RangeSmoother(shown: waiting);
  }

  @override
  List<Object?> get props => [shown, pending, pendingSince];
}
