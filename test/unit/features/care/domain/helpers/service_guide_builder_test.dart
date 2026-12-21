import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_specs.dart';
import 'package:saddle/features/care/domain/entities/service_entry.dart';
import 'package:saddle/features/care/domain/entities/service_plan.dart';
import 'package:saddle/features/care/domain/enums/service_due_by.dart';
import 'package:saddle/features/care/domain/enums/service_kind.dart';
import 'package:saddle/features/care/domain/enums/service_status.dart';
import 'package:saddle/features/care/domain/enums/service_vehicle_kind.dart';
import 'package:saddle/features/care/domain/enums/service_work.dart';
import 'package:saddle/features/care/domain/helpers/service_guide_builder.dart';

void main() {
  final purchased = VehicleProfile(
    purchaseDate: DateTime(2026, 1, 10),
    purchaseOdometerKm: 5,
    serviceIntervalKm: 3000,
    serviceIntervalMonths: 6,
  );

  ServicePlan plan({
    VehicleProfile? profile,
    VehicleSpecs specs = VehicleSpecs.ntorq,
    ServiceVehicleKind vehicle = ServiceVehicleKind.scooter,
    int? odometerKm,
    DateTime? today,
  }) => ServiceGuideBuilder.build(
    specs: specs,
    profile: profile ?? purchased,
    vehicle: vehicle,
    odometerKm: odometerKm,
    today: today ?? DateTime(2026, 1, 20),
  );

  List<ServiceEntry> free(ServicePlan plan) =>
      plan.entries.where((entry) => entry.kind.isFree).toList();

  List<ServiceEntry> periodic(ServicePlan plan) =>
      plan.entries.where((entry) => !entry.kind.isFree).toList();

  group('free service milestones', () {
    test('are measured from the purchase odometer and date', () {
      final result = plan(odometerKm: 300);
      final entries = free(result);
      expect(entries.map((entry) => entry.dueKm), [1005, 4005, 7005]);
      expect(entries.map((entry) => entry.dueDate), [
        DateTime(2026, 2, 10),
        DateTime(2026, 5, 10),
        DateTime(2026, 8, 10),
      ]);
      expect(entries.first.kmLeft, 705);
      expect(entries.first.daysLeft, 21);
      expect(entries.first.status, ServiceStatus.upcoming);
      expect(result.next, entries.first);
    });

    test('start from zero when only the model defaults are known', () {
      final result = plan(profile: const VehicleProfile(), odometerKm: 100);
      expect(free(result).map((entry) => entry.dueKm), [1000, 4000, 7000]);
      expect(free(result).map((entry) => entry.dueDate), [null, null, null]);
      expect(result.detailsMissing, isTrue);
    });

    test('a recorded service marks the matching milestone done', () {
      final result = plan(
        profile: purchased.copyWith(
          lastServiceOdometerKm: 1100,
          lastServiceDate: DateTime(2026, 2, 8),
        ),
        odometerKm: 1200,
        today: DateTime(2026, 2, 20),
      );
      final entries = free(result);
      expect(entries.first.status, ServiceStatus.done);
      expect(entries.first.doneOdometerKm, 1100);
      expect(entries.first.doneDate, DateTime(2026, 2, 8));
      expect(entries[1].status, isNot(ServiceStatus.done));
      expect(result.next, entries[1]);
      expect(result.completed, hasLength(1));
    });

    test('an early service still counts for its milestone', () {
      final result = plan(
        profile: purchased.copyWith(lastServiceOdometerKm: 3600),
        odometerKm: 3700,
      );
      expect(free(result).map((entry) => entry.status.isDone), [
        true,
        true,
        false,
      ]);
    });

    test('lapsed milestones far behind the odometer are dropped', () {
      final result = plan(profile: const VehicleProfile(), odometerKm: 5200);
      expect(free(result).map((entry) => entry.dueKm), [4000, 7000]);
      expect(free(result).first.status, ServiceStatus.overdue);
    });

    test('a bike bought used has no free services', () {
      final result = plan(
        profile: purchased.copyWith(purchaseOdometerKm: 15000),
        odometerKm: 15500,
      );
      expect(free(result), isEmpty);
      expect(periodic(result).first.dueKm, 18000);
    });
  });

  group('periodic services', () {
    final afterFree = purchased.copyWith(
      lastServiceOdometerKm: 7100,
      lastServiceDate: DateTime(2026, 8, 12),
    );

    test('follow the last free milestone until a service is recorded', () {
      final result = plan(odometerKm: 300);
      expect(periodic(result).map((entry) => entry.dueKm), [
        10005,
        13005,
        16005,
      ]);
      expect(periodic(result).first.dueDate, DateTime(2027, 2, 10));
      expect(periodic(result).first.sequence, 4);
    });

    test('start from the last recorded service', () {
      final result = plan(
        profile: afterFree,
        odometerKm: 8000,
        today: DateTime(2027),
      );
      expect(free(result).every((entry) => entry.status.isDone), isTrue);
      final next = result.next!;
      expect(next.kind, ServiceKind.periodic);
      expect(next.dueKm, 10100);
      expect(next.dueDate, DateTime(2027, 2, 12));
      expect(next.kmLeft, 2100);
      expect(next.daysLeft, 42);
      expect(next.status, ServiceStatus.upcoming);
      expect(next.dueBy, ServiceDueBy.date);
      expect(next.progress, closeTo(0.77, 0.02));
    });

    test('roll over to the interval the odometer has reached', () {
      final result = plan(
        profile: afterFree,
        odometerKm: 14000,
        today: DateTime(2027),
      );
      expect(periodic(result).map((entry) => entry.dueKm), [
        13100,
        16100,
        19100,
      ]);
      expect(result.next!.status, ServiceStatus.overdue);
      expect(result.next!.kmLeft, -900);
      expect(result.next!.sequence, 5);
    });

    test('a service recorded past the free ones is shown as done', () {
      final result = plan(
        profile: purchased.copyWith(
          lastServiceOdometerKm: 11000,
          lastServiceDate: DateTime(2027, 3),
        ),
        odometerKm: 11200,
        today: DateTime(2027, 3, 5),
      );
      final done = result.completed.last;
      expect(done.kind, ServiceKind.periodic);
      expect(done.doneOdometerKm, 11000);
      expect(result.next!.dueKm, 14000);
    });

    test('uses the profile interval over the model default', () {
      final result = plan(
        profile: purchased.copyWith(
          serviceIntervalKm: 2000,
          serviceIntervalMonths: 4,
        ),
        odometerKm: 300,
      );
      expect(result.intervalKm, 2000);
      expect(result.intervalMonths, 4);
      expect(periodic(result).first.dueKm, 9005);
      expect(periodic(result).first.dueDate, DateTime(2026, 12, 10));
    });

    test('falls back to the model interval when the profile has none', () {
      final result = plan(profile: const VehicleProfile(), odometerKm: 0);
      expect(result.intervalKm, VehicleSpecs.ntorq.serviceIntervalKm);
      expect(result.intervalMonths, VehicleSpecs.ntorq.serviceIntervalMonths);
    });
  });

  group('status', () {
    final afterFree = purchased.copyWith(
      lastServiceOdometerKm: 7100,
      lastServiceDate: DateTime(2026, 8, 12),
    );

    test('is due soon within the care margins', () {
      final result = plan(
        profile: afterFree,
        odometerKm: 9900,
        today: DateTime(2026, 11),
      );
      expect(result.next!.status, ServiceStatus.soon);
      expect(result.next!.kmLeft, 200);
      expect(result.next!.status.isDue, isTrue);
    });

    test('is overdue past the due odometer', () {
      final result = plan(
        profile: afterFree,
        odometerKm: 10200,
        today: DateTime(2026, 11),
      );
      expect(result.next!.status, ServiceStatus.overdue);
      expect(result.next!.dueBy, ServiceDueBy.km);
    });

    test('uses the date when it comes before the odometer', () {
      final result = plan(
        profile: afterFree,
        odometerKm: 8000,
        today: DateTime(2027, 2, 20),
      );
      final next = result.next!;
      expect(next.kmLeft, 2100);
      expect(next.daysLeft, -8);
      expect(next.status, ServiceStatus.overdue);
      expect(next.dueBy, ServiceDueBy.date);
    });

    test('is due soon by date alone', () {
      final result = plan(
        profile: afterFree,
        odometerKm: 8000,
        today: DateTime(2027, 2),
      );
      expect(result.next!.daysLeft, 11);
      expect(result.next!.status, ServiceStatus.soon);
    });

    test('without an odometer it still works from the date', () {
      final result = plan(profile: afterFree, today: DateTime(2027, 2, 20));
      expect(result.next!.kmLeft, isNull);
      expect(result.next!.status, ServiceStatus.overdue);
    });

    test('details are not missing once purchase and intervals are set', () {
      expect(plan(odometerKm: 0).detailsMissing, isFalse);
      expect(
        plan(profile: purchased.copyWith(purchaseDate: null)).detailsMissing,
        isTrue,
      );
    });
  });

  group('checklists', () {
    test('a scooter gets oil, CVT and filter work', () {
      final result = plan(profile: const VehicleProfile());
      final second = free(result)[1].work;
      expect(second, contains(ServiceWork.engineOilChange));
      expect(second, contains(ServiceWork.cvtInspection));
      expect(second, isNot(contains(ServiceWork.chainCare)));
      expect(second, isNot(contains(ServiceWork.evBatteryHealth)));
    });

    test('a motorcycle gets chain care instead of the CVT', () {
      final result = plan(
        profile: const VehicleProfile(),
        specs: VehicleSpecs.raider,
        vehicle: ServiceVehicleKind.motorcycle,
      );
      final work = free(result)[1].work;
      expect(work, contains(ServiceWork.chainCare));
      expect(work, isNot(contains(ServiceWork.cvtInspection)));
    });

    test('an electric scooter has no oil, plug or filter work', () {
      final result = plan(
        profile: const VehicleProfile(),
        specs: VehicleSpecs.iqube,
        vehicle: ServiceVehicleKind.electric,
      );
      for (final entry in result.entries) {
        expect(entry.work, contains(ServiceWork.evBatteryHealth));
        expect(entry.work, contains(ServiceWork.evSoftware));
        expect(entry.work, isNot(contains(ServiceWork.engineOilChange)));
        expect(entry.work, isNot(contains(ServiceWork.sparkPlugCheck)));
        expect(entry.work, isNot(contains(ServiceWork.airFilterClean)));
      }
      expect(free(result).map((entry) => entry.dueKm), [1000, 6000, 12000]);
    });

    test('major services replace the plug and air filter', () {
      final result = plan(profile: const VehicleProfile());
      final third = free(result)[2].work;
      expect(third, contains(ServiceWork.sparkPlugReplace));
      expect(third, contains(ServiceWork.airFilterReplace));
      expect(third, contains(ServiceWork.gearOilChange));
      final first = free(result).first.work;
      expect(first, contains(ServiceWork.sparkPlugCheck));
      expect(first, isNot(contains(ServiceWork.sparkPlugReplace)));
    });

    test('only replaced parts map to care items', () {
      final result = plan(profile: const VehicleProfile());
      final items = [for (final work in free(result)[2].work) ?work.careItem];
      expect(items, hasLength(3));
      expect(
        free(result).first.work.map((work) => work.careItem).nonNulls,
        hasLength(1),
      );
    });
  });
}
