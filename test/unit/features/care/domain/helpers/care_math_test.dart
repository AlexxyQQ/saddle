import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/entities/fuel_anchor.dart';
import 'package:saddle/features/care/domain/entities/care_record.dart';
import 'package:saddle/features/care/domain/entities/care_status.dart';
import 'package:saddle/features/care/domain/entities/fill.dart';
import 'package:saddle/features/care/domain/enums/care_item.dart';
import 'package:saddle/features/care/domain/enums/care_urgency.dart';
import 'package:saddle/features/care/domain/helpers/care_math.dart';

Fill fill(int odoKm, double? litres, {bool full = true, double? cost}) => Fill(
  id: odoKm,
  t: odoKm,
  bike: 'bike',
  odometerTenths: odoKm * 10,
  litres: litres,
  cost: cost,
  full: full,
  auto: false,
);

void main() {
  final today = DateTime.utc(2026, 11, 6);

  group('fuel anchor', () {
    FuelAnchor? anchor(
      List<Fill> fills, {
      double? tank = 5,
      double? kmpl = 40,
    }) => CareMath.fuelAnchor(fills: fills, tankLitres: tank, kmpl: kmpl);

    test('a full fill is a full tank even without litres', () {
      expect(
        anchor([fill(100, null)]),
        const FuelAnchor(odometerTenths: 1000, litres: 5),
      );
    });

    test('starts at the latest full fill by odometer', () {
      expect(
        anchor([fill(300, 4), fill(0, 5), fill(150, 2, full: false)]),
        const FuelAnchor(odometerTenths: 3000, litres: 5),
      );
    });

    test('adds later partial fills to what was left', () {
      expect(
        anchor([
          fill(180, 1, full: false),
          fill(0, 5),
          fill(100, 1, full: false),
        ]),
        const FuelAnchor(odometerTenths: 1800, litres: 2.5),
      );
    });

    test('never goes below empty or above the tank', () {
      expect(anchor([fill(0, 5), fill(400, 1, full: false)])?.litres, 1);
      expect(anchor([fill(0, 5), fill(40, 4, full: false)])?.litres, 5);
    });

    test('is unknown with unknown litres or no full fill', () {
      expect(anchor([fill(0, 5), fill(40, null, full: false)]), isNull);
      expect(anchor([fill(0, 2, full: false)]), isNull);
      expect(anchor(const []), isNull);
    });

    test('needs a tank and a mileage', () {
      expect(anchor([fill(0, 5)], tank: null), isNull);
      expect(anchor([fill(0, 5)], kmpl: null), isNull);
    });
  });

  test('full to full mileage includes partial fills between', () {
    final spans = CareMath.spans(
      fills: [fill(300, 4), fill(0, 5), fill(150, 2, full: false)],
    );
    expect(spans, hasLength(1));
    expect(spans.single.km, closeTo(300, 0.001));
    expect(spans.single.litres, closeTo(6, 0.001));
    expect(spans.single.kmpl, closeTo(50, 0.001));
    expect(CareMath.averageKmpl(spans: spans), closeTo(50, 0.001));
  });

  test('a span with unknown litres is skipped', () {
    final spans = CareMath.spans(
      fills: [fill(0, 5), fill(100, null), fill(250, 3)],
    );
    expect(spans, hasLength(1));
    expect(spans.single.km, closeTo(150, 0.001));
    expect(spans.single.kmpl, closeTo(50, 0.001));
  });

  test('no mileage with one fill', () {
    expect(CareMath.spans(fills: [fill(0, 5)]), isEmpty);
    expect(CareMath.averageKmpl(spans: const []), isNull);
  });

  test('cost per km needs priced spans', () {
    final spans = CareMath.spans(
      fills: [fill(0, 5, cost: 500), fill(200, 4, cost: 420)],
    );
    expect(CareMath.costPerKm(spans: spans), closeTo(2.1, 0.001));
    expect(
      CareMath.costPerKm(
        spans: CareMath.spans(fills: [fill(0, 5), fill(200, 4)]),
      ),
      isNull,
    );
  });

  test('distance item status', () {
    const oil = CareRecord(
      item: CareItem.engineOil,
      everyKm: 3000,
      doneOdometerTenths: 10000,
    );
    CareUrgency at(int? odo, {CareRecord record = oil}) => CareMath.status(
      record: record,
      odometerTenths: odo,
      today: today,
    ).urgency;
    expect(at(20000), CareUrgency.ok);
    expect(
      CareMath.status(record: oil, odometerTenths: 20000, today: today).kmLeft,
      2000,
    );
    expect(at(38500), CareUrgency.soon);
    expect(at(41000), CareUrgency.overdue);
    expect(
      at(41000, record: const CareRecord(item: CareItem.engineOil)),
      CareUrgency.unknown,
    );
    expect(at(null), CareUrgency.unknown);
  });

  test('paper status counts days to the due date', () {
    CareStatus statusOf(int days) => CareMath.status(
      record: CareRecord(
        item: CareItem.puc,
        due: today.add(Duration(days: days)),
      ),
      odometerTenths: null,
      today: today,
    );
    expect(statusOf(40).urgency, CareUrgency.ok);
    expect(statusOf(15).urgency, CareUrgency.soon);
    expect(statusOf(-1).urgency, CareUrgency.overdue);
    expect(statusOf(-1).daysLeft, -1);
  });

  test('display text fits the text frame', () {
    final oil = CareMath.status(
      record: const CareRecord(
        item: CareItem.engineOil,
        everyKm: 3000,
        doneOdometerTenths: 10000,
      ),
      odometerTenths: 38800,
      today: today,
    );
    expect(oil.displayText, 'OIL IN 120 KM');
    final insurance = CareMath.status(
      record: CareRecord(
        item: CareItem.insurance,
        due: today.subtract(const Duration(days: 2)),
      ),
      odometerTenths: null,
      today: today,
    );
    expect(insurance.displayText, 'INSURANCE EXPIRED');
    for (final item in CareItem.values) {
      final soon = CareMath.status(
        record: CareRecord(
          item: item,
          everyKm: CareMath.soonKm,
          doneOdometerTenths: 0,
          due: today.add(const Duration(days: CareMath.soonDays)),
        ),
        odometerTenths: 0,
        today: today,
      );
      final late = CareMath.status(
        record: CareRecord(
          item: item,
          everyKm: 1,
          doneOdometerTenths: 0,
          due: today.subtract(const Duration(days: 1)),
        ),
        odometerTenths: 100,
        today: today,
      );
      expect(soon.displayText.length, lessThanOrEqualTo(17));
      expect(late.displayText.length, lessThanOrEqualTo(17));
    }
  });

  test('EV care items skip engine and PUC', () {
    expect(CareItem.values.where((item) => item.forEv), [
      CareItem.brakes,
      CareItem.insurance,
    ]);
  });

  test('due and most urgent pick overdue first and skip EV-only items', () {
    final records = [
      const CareRecord(
        item: CareItem.engineOil,
        everyKm: 3000,
        doneOdometerTenths: 0,
      ),
      const CareRecord(
        item: CareItem.brakes,
        everyKm: 6000,
        doneOdometerTenths: 0,
      ),
    ];
    final due = CareMath.due(
      records: records,
      odometerTenths: 31000,
      today: today,
      ev: false,
    );
    expect(due.map((status) => status.record.item), [CareItem.engineOil]);
    expect(
      CareMath.mostUrgent(
        statuses: CareMath.statuses(
          records: records,
          odometerTenths: 31000,
          today: today,
          ev: false,
        ),
      )?.record.item,
      CareItem.engineOil,
    );
    expect(
      CareMath.due(
        records: records,
        odometerTenths: 31000,
        today: today,
        ev: true,
      ),
      isEmpty,
    );
    expect(CareMath.mostUrgent(statuses: const []), isNull);
  });

  test('soon starts 200 km or 15 days before due', () {
    const oil = CareRecord(
      item: CareItem.engineOil,
      everyKm: 3000,
      doneOdometerTenths: 0,
    );
    CareUrgency km(int odo) =>
        CareMath.status(record: oil, odometerTenths: odo, today: today).urgency;
    expect(km(27990), CareUrgency.ok);
    expect(km(28000), CareUrgency.soon);
    expect(km(30000), CareUrgency.soon);
    expect(km(30010), CareUrgency.overdue);
    CareUrgency days(int left) => CareMath.status(
      record: CareRecord(
        item: CareItem.insurance,
        due: today.add(Duration(days: left)),
      ),
      odometerTenths: null,
      today: today,
    ).urgency;
    expect(days(16), CareUrgency.ok);
    expect(days(15), CareUrgency.soon);
    expect(days(0), CareUrgency.soon);
    expect(
      CareMath.status(
        record: const CareRecord(item: CareItem.insurance),
        odometerTenths: 0,
        today: today,
      ).urgency,
      CareUrgency.unknown,
    );
  });

  group('learned mileage', () {
    test('needs at least two full tank spans', () {
      final one = CareMath.spans(fills: [fill(0, 5), fill(250, 5)]);
      expect(CareMath.learnedKmpl(spans: one), isNull);
      final two = CareMath.spans(
        fills: [fill(0, 5), fill(250, 5), fill(450, 4)],
      );
      expect(two, hasLength(2));
      expect(CareMath.learnedKmpl(spans: two), closeTo(50, 0.001));
    });

    test('weights the spans by litres', () {
      final spans = CareMath.spans(
        fills: [fill(0, 5), fill(200, 5), fill(300, 2)],
      );
      expect(CareMath.learnedKmpl(spans: spans), closeTo(300 / 7, 0.001));
    });

    test('is null without spans', () {
      expect(CareMath.learnedKmpl(spans: const []), isNull);
    });
  });
}
