import 'dart:math' as math;

import '../../../../core/services/vehicle/domain/entities/fuel_anchor.dart';
import '../entities/care_record.dart';
import '../entities/care_status.dart';
import '../entities/fill.dart';
import '../entities/fuel_span.dart';
import '../enums/care_urgency.dart';

abstract final class CareMath {
  static const int soonKm = 200;
  static const int soonDays = 15;
  static const int minLearnedSpans = 2;

  static List<Fill> byOdometer({required List<Fill> fills}) =>
      [...fills]..sort((a, b) {
        final byOdo = a.odometerTenths.compareTo(b.odometerTenths);
        return byOdo != 0 ? byOdo : a.t.compareTo(b.t);
      });

  static FuelAnchor? fuelAnchor({
    required List<Fill> fills,
    required double? tankLitres,
    required double? kmpl,
  }) {
    if (tankLitres == null || kmpl == null) {
      return null;
    }
    final sorted = byOdometer(fills: fills);
    final full = sorted.lastIndexWhere((fill) => fill.full);
    if (full < 0) {
      return null;
    }
    var odometer = sorted[full].odometerTenths;
    var left = tankLitres;
    for (final fill in sorted.skip(full + 1)) {
      final poured = fill.litres;
      if (poured == null) {
        return null;
      }
      final used = (fill.odometerTenths - odometer) / 10 / kmpl;
      left = math.min(tankLitres, math.max(0, left - used) + poured);
      odometer = fill.odometerTenths;
    }
    return FuelAnchor(odometerTenths: odometer, litres: left);
  }

  static List<FuelSpan> spans({required List<Fill> fills}) {
    final sorted = byOdometer(fills: fills);
    final out = <FuelSpan>[];
    Fill? start;
    var litres = 0.0;
    double? cost = 0;
    var known = true;
    for (final fill in sorted) {
      if (start != null) {
        final poured = fill.litres;
        if (poured == null) {
          known = false;
        } else {
          litres += poured;
        }
        final paid = fill.cost;
        cost = cost != null && paid != null ? cost + paid : null;
      }
      if (!fill.full) {
        continue;
      }
      if (start != null &&
          known &&
          litres > 0 &&
          fill.odometerTenths > start.odometerTenths) {
        out.add(
          FuelSpan(
            fromTenths: start.odometerTenths,
            toTenths: fill.odometerTenths,
            litres: litres,
            cost: cost,
          ),
        );
      }
      start = fill;
      litres = 0;
      cost = 0;
      known = true;
    }
    return out;
  }

  static double? averageKmpl({required List<FuelSpan> spans}) {
    final litres = spans.fold<double>(0, (sum, span) => sum + span.litres);
    return litres > 0
        ? spans.fold<double>(0, (sum, span) => sum + span.km) / litres
        : null;
  }

  static double? learnedKmpl({required List<FuelSpan> spans}) =>
      spans.length < minLearnedSpans ? null : averageKmpl(spans: spans);

  static double? costPerKm({required List<FuelSpan> spans}) {
    final priced = spans.where((span) => span.cost != null);
    final km = priced.fold<double>(0, (sum, span) => sum + span.km);
    return km > 0
        ? priced.fold<double>(0, (sum, span) => sum + span.cost!) / km
        : null;
  }

  static CareStatus status({
    required CareRecord record,
    required int? odometerTenths,
    required DateTime today,
  }) {
    if (record.item.byDate) {
      final due = record.due;
      if (due == null) {
        return CareStatus(record: record, urgency: CareUrgency.unknown);
      }
      final days = daysBetween(from: today, to: due);
      final urgency = days < 0
          ? CareUrgency.overdue
          : days <= soonDays
          ? CareUrgency.soon
          : CareUrgency.ok;
      return CareStatus(record: record, urgency: urgency, daysLeft: days);
    }
    final every = record.everyKm;
    final done = record.doneOdometerTenths;
    final now = odometerTenths;
    if (every == null || done == null || now == null) {
      return CareStatus(record: record, urgency: CareUrgency.unknown);
    }
    final left = (done + every * 10 - now) ~/ 10;
    final urgency = left < 0
        ? CareUrgency.overdue
        : left <= soonKm
        ? CareUrgency.soon
        : CareUrgency.ok;
    return CareStatus(record: record, urgency: urgency, kmLeft: left);
  }

  static int daysBetween({required DateTime from, required DateTime to}) =>
      DateTime.utc(
        to.year,
        to.month,
        to.day,
      ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

  static List<CareStatus> statuses({
    required List<CareRecord> records,
    required int? odometerTenths,
    required DateTime today,
    required bool ev,
  }) => [
    for (final record in records)
      if (!ev || record.item.forEv)
        status(record: record, odometerTenths: odometerTenths, today: today),
  ];

  static List<CareStatus> due({
    required List<CareRecord> records,
    required int? odometerTenths,
    required DateTime today,
    required bool ev,
  }) => statuses(
    records: records,
    odometerTenths: odometerTenths,
    today: today,
    ev: ev,
  ).where((status) => status.urgency.isDue).toList();

  static CareStatus? mostUrgent({required List<CareStatus> statuses}) {
    final known = statuses
        .where((status) => status.urgency != CareUrgency.unknown)
        .toList();
    if (known.isEmpty) {
      return null;
    }
    int left(CareStatus status) =>
        status.kmLeft ?? (status.daysLeft ?? 0) * 100;
    known.sort((a, b) {
      final byRank = a.urgency.rank.compareTo(b.urgency.rank);
      return byRank != 0 ? byRank : left(a).compareTo(left(b));
    });
    return known.first;
  }
}
