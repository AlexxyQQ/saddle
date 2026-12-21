import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/services/notification/domain/local_notifier.dart';
import 'package:saddle/features/care/domain/entities/care_alert.dart';
import 'package:saddle/features/care/domain/entities/care_record.dart';
import 'package:saddle/features/care/domain/entities/care_status.dart';
import 'package:saddle/features/care/domain/enums/care_item.dart';
import 'package:saddle/features/care/domain/enums/care_urgency.dart';
import 'package:saddle/features/care/domain/usecases/watch_care_alerts_use_case.dart';
import 'package:saddle/features/care/presentation/formatters/care_alert_content.dart';
import 'package:saddle/features/care/presentation/notifiers/care_alert_notifier.dart';

import '../../../../../widget/helpers/test_app.dart';

class MockWatchAlerts extends Mock implements WatchCareAlertsUseCase {}

class FakeNotifier implements ILocalNotifier {
  final shown = <(int, String, String)>[];
  bool fail = false;

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
  }) async {
    if (fail) {
      throw StateError('denied');
    }
    shown.add((id, title, body));
  }
}

void main() {
  late StreamController<CareAlert> alerts;
  late MockWatchAlerts watchAlerts;
  late FakeNotifier notifier;
  late CareAlertNotifier careNotifier;

  setUpAll(loadTestTranslations);

  setUp(() {
    alerts = StreamController<CareAlert>.broadcast(sync: true);
    watchAlerts = MockWatchAlerts();
    notifier = FakeNotifier();
    when(() => watchAlerts()).thenAnswer((_) => alerts.stream);
    careNotifier = CareAlertNotifier(
      watchAlerts: watchAlerts,
      notifier: notifier,
    )..start();
  });

  tearDown(() async {
    await careNotifier.stop();
    await alerts.close();
  });

  test('a refuel shows the odometer', () async {
    alerts.add(
      const CareAlert.refuel(odometerKm: 1234.56, fromBars: 1, toBars: 5),
    );
    await pumpEventQueue();
    expect(notifier.shown.single, (
      CareAlertContent.refuelId,
      'Refuel detected',
      'Logged a fill at 1234.6 km. Add the litres to track mileage.',
    ));
  });

  test('low fuel prefers the range and falls back to bars', () async {
    alerts
      ..add(const CareAlert.lowFuel(rangeKm: 20, bars: 1))
      ..add(const CareAlert.lowFuel(bars: 1));
    await pumpEventQueue();
    expect(notifier.shown, [
      (CareAlertContent.lowFuelId, 'Low fuel', 'About 20 km of range left.'),
      (CareAlertContent.lowFuelId, 'Low fuel', 'Fuel is down to 1 bar.'),
    ]);
  });

  test('due items are listed one per line', () async {
    alerts.add(
      const CareAlert.due(
        items: [
          CareStatus(
            record: CareRecord(item: CareItem.engineOil),
            urgency: CareUrgency.soon,
            kmLeft: 120,
          ),
          CareStatus(
            record: CareRecord(item: CareItem.puc),
            urgency: CareUrgency.overdue,
            daysLeft: -2,
          ),
        ],
      ),
    );
    await pumpEventQueue();
    expect(notifier.shown.single, (
      CareAlertContent.dueId,
      'Care due',
      'Engine oil: 120 km left\nPollution certificate: Expired 2 days ago',
    ));
  });

  test(
    'a failed notification is swallowed and later alerts still show',
    () async {
      notifier.fail = true;
      alerts.add(const CareAlert.lowFuel(rangeKm: 20));
      await pumpEventQueue();
      notifier.fail = false;
      alerts.add(const CareAlert.lowFuel(rangeKm: 19));
      await pumpEventQueue();
      expect(notifier.shown, hasLength(1));
    },
  );

  test('start is idempotent and stop unsubscribes', () async {
    careNotifier.start();
    verify(() => watchAlerts()).called(1);
    await careNotifier.stop();
    alerts.add(const CareAlert.lowFuel(rangeKm: 20));
    await pumpEventQueue();
    expect(notifier.shown, isEmpty);
  });
}
