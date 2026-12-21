import 'dart:math' as math;

import '../../../../core/services/vehicle/domain/entities/service_milestone.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_profile.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_specs.dart';
import '../entities/service_entry.dart';
import '../entities/service_plan.dart';
import '../enums/service_due_by.dart';
import '../enums/service_kind.dart';
import '../enums/service_status.dart';
import '../enums/service_vehicle_kind.dart';
import 'care_math.dart';
import 'service_checklist.dart';

abstract final class ServiceGuideBuilder {
  static const int periodicCount = 3;

  static ServicePlan build({
    required VehicleSpecs specs,
    required VehicleProfile profile,
    required ServiceVehicleKind vehicle,
    required int? odometerKm,
    required DateTime today,
  }) {
    final intervalKm =
        _positive(profile.serviceIntervalKm) ?? specs.serviceIntervalKm;
    final intervalMonths =
        _positive(profile.serviceIntervalMonths) ?? specs.serviceIntervalMonths;
    final baseKm = profile.purchaseOdometerKm;
    final baseDate = profile.purchaseDate;
    final lastKm = profile.lastServiceOdometerKm;
    final lastDate = profile.lastServiceDate;
    final milestones = specs.freeServices;
    final usedBike =
        baseKm != null && milestones.isNotEmpty && baseKm > milestones.first.km;
    final freeMilestones = usedBike ? const <ServiceMilestone>[] : milestones;
    ServiceEntry make({
      required ServiceKind kind,
      required int sequence,
      required int? dueKm,
      required DateTime? dueDate,
      required int? fromKm,
      required DateTime? fromDate,
      bool done = false,
    }) => _entry(
      vehicle: vehicle,
      kind: kind,
      sequence: sequence,
      dueKm: dueKm,
      dueDate: dueDate,
      fromKm: fromKm,
      fromDate: fromDate,
      odometerKm: odometerKm,
      today: today,
      done: done,
    );

    final entries = <ServiceEntry>[];
    var previousKm = baseKm ?? 0;
    var previousDate = baseDate;
    var allDone = freeMilestones.isNotEmpty;
    for (var index = 0; index < freeMilestones.length; index++) {
      final milestone = freeMilestones[index];
      final dueKm = (baseKm ?? 0) + milestone.km;
      final dueDate = baseDate == null
          ? null
          : addMonths(from: baseDate, months: milestone.months);
      final done = _matched(
        lastKm: lastKm,
        lastDate: lastDate,
        dueKm: dueKm,
        fromKm: previousKm,
        dueDate: dueDate,
        fromDate: previousDate,
      );
      allDone = allDone && done;
      final lapsed =
          !done && odometerKm != null && odometerKm > dueKm + intervalKm;
      if (!lapsed) {
        entries.add(
          make(
            kind: ServiceKind.free,
            sequence: index + 1,
            dueKm: dueKm,
            dueDate: dueDate,
            fromKm: previousKm,
            fromDate: previousDate,
            done: done,
          ),
        );
      }
      previousKm = dueKm;
      previousDate = dueDate;
    }

    final lastFreeKm = previousKm;
    final lastFreeDate = previousDate;
    final beyondFree =
        allDone && lastKm != null && lastKm > lastFreeKm + intervalKm ~/ 2;
    final recorded = lastKm != null || lastDate != null;
    if (beyondFree || (freeMilestones.isEmpty && recorded)) {
      entries.add(
        make(
          kind: ServiceKind.periodic,
          sequence: freeMilestones.length,
          dueKm: lastKm,
          dueDate: lastDate,
          fromKm: null,
          fromDate: null,
          done: true,
        ).copyWith(doneOdometerKm: lastKm, doneDate: lastDate),
      );
    } else {
      final index = entries.lastIndexWhere((entry) => entry.status.isDone);
      if (index >= 0) {
        entries[index] = entries[index].copyWith(
          doneOdometerKm: lastKm,
          doneDate: lastDate,
        );
      }
    }

    final int anchorKm;
    final DateTime? anchorDate;
    if (freeMilestones.isEmpty) {
      anchorKm = lastKm ?? baseKm ?? 0;
      anchorDate = lastDate ?? baseDate;
    } else if (allDone) {
      anchorKm = lastKm ?? lastFreeKm;
      anchorDate = lastDate ?? lastFreeDate;
    } else {
      anchorKm = lastFreeKm;
      anchorDate = lastFreeDate;
    }

    var first = 1;
    if (odometerKm != null) {
      first = math.max(first, (odometerKm - anchorKm) ~/ intervalKm);
    }
    if (anchorDate != null && intervalMonths > 0) {
      first = math.max(
        first,
        monthsBetween(from: anchorDate, to: today) ~/ intervalMonths,
      );
    }
    for (var k = first; k < first + periodicCount; k++) {
      entries.add(
        make(
          kind: ServiceKind.periodic,
          sequence: freeMilestones.length + k,
          dueKm: anchorKm + k * intervalKm,
          dueDate: anchorDate == null
              ? null
              : addMonths(from: anchorDate, months: k * intervalMonths),
          fromKm: anchorKm + (k - 1) * intervalKm,
          fromDate: anchorDate == null
              ? null
              : addMonths(from: anchorDate, months: (k - 1) * intervalMonths),
        ),
      );
    }

    final nextIndex = entries.indexWhere((entry) => !entry.status.isDone);
    if (nextIndex >= 0) {
      entries[nextIndex] = entries[nextIndex].copyWith(isNext: true);
    }
    return ServicePlan(
      vehicle: vehicle,
      intervalKm: intervalKm,
      intervalMonths: intervalMonths,
      entries: entries,
      detailsMissing:
          profile.purchaseDate == null ||
          profile.serviceIntervalKm == null ||
          profile.serviceIntervalMonths == null,
    );
  }

  static ServiceEntry _entry({
    required ServiceVehicleKind vehicle,
    required ServiceKind kind,
    required int sequence,
    required int? dueKm,
    required DateTime? dueDate,
    required int? fromKm,
    required DateTime? fromDate,
    required int? odometerKm,
    required DateTime today,
    required bool done,
  }) {
    final work = ServiceChecklist.of(vehicle: vehicle, sequence: sequence);
    if (done) {
      return ServiceEntry(
        kind: kind,
        sequence: sequence,
        status: ServiceStatus.done,
        work: work,
        progress: 1,
        dueKm: dueKm,
        dueDate: dueDate,
      );
    }
    final kmLeft = dueKm != null && odometerKm != null
        ? dueKm - odometerKm
        : null;
    final daysLeft = dueDate == null
        ? null
        : CareMath.daysBetween(from: today, to: dueDate);
    final overdue =
        (kmLeft != null && kmLeft < 0) || (daysLeft != null && daysLeft < 0);
    final soon =
        (kmLeft != null && kmLeft <= CareMath.soonKm) ||
        (daysLeft != null && daysLeft <= CareMath.soonDays);
    final kmProgress = kmLeft == null || fromKm == null || dueKm == null
        ? null
        : _used(left: kmLeft, span: dueKm - fromKm);
    final dateProgress = daysLeft == null || fromDate == null
        ? null
        : _used(
            left: daysLeft,
            span: CareMath.daysBetween(from: fromDate, to: dueDate!),
          );
    final ServiceDueBy? dueBy = kmProgress == null && dateProgress == null
        ? (kmLeft != null
              ? ServiceDueBy.km
              : daysLeft != null
              ? ServiceDueBy.date
              : null)
        : (kmProgress ?? -1) >= (dateProgress ?? -1)
        ? ServiceDueBy.km
        : ServiceDueBy.date;
    return ServiceEntry(
      kind: kind,
      sequence: sequence,
      status: overdue
          ? ServiceStatus.overdue
          : soon
          ? ServiceStatus.soon
          : ServiceStatus.upcoming,
      work: work,
      progress: math.max(kmProgress ?? 0, dateProgress ?? 0),
      dueKm: dueKm,
      dueDate: dueDate,
      kmLeft: kmLeft,
      daysLeft: daysLeft,
      dueBy: dueBy,
    );
  }

  static double? _used({required int left, required int span}) =>
      span <= 0 ? null : ((span - left) / span).clamp(0.0, 1.0);

  static bool _matched({
    required int? lastKm,
    required DateTime? lastDate,
    required int dueKm,
    required int fromKm,
    required DateTime? dueDate,
    required DateTime? fromDate,
  }) {
    if (lastKm != null && lastKm >= dueKm - (dueKm - fromKm) ~/ 2) {
      return true;
    }
    if (lastDate != null && dueDate != null && fromDate != null) {
      final half = CareMath.daysBetween(from: fromDate, to: dueDate) ~/ 2;
      return CareMath.daysBetween(from: dueDate, to: lastDate) >= -half;
    }
    return false;
  }

  static int? _positive(int? value) =>
      value != null && value > 0 ? value : null;

  static DateTime addMonths({required DateTime from, required int months}) {
    final total = from.month - 1 + months;
    final year = from.year + total ~/ 12;
    final month = total % 12 + 1;
    final lastDay = DateTime(year, month + 1, 0).day;
    final day = from.day < lastDay ? from.day : lastDay;
    return from.isUtc
        ? DateTime.utc(year, month, day)
        : DateTime(year, month, day);
  }

  static int monthsBetween({required DateTime from, required DateTime to}) {
    final months = (to.year - from.year) * 12 + to.month - from.month;
    return to.day < from.day ? months - 1 : months;
  }
}
