import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/enums/maneuver.dart';
import 'package:saddle/features/ride_assist/data/helpers/maps_notification_parser.dart';

void main() {
  test('distance in the title', () {
    final step = MapsNotificationParser.parse(
      title: '300 m',
      text: 'Turn right onto MG Road',
      subText: '12 min · 4.5 km · 10:42 ETA',
    )!;
    expect(step.distanceToTurnM, 300);
    expect(step.instruction, 'Turn right onto MG Road');
    expect(step.maneuver, Maneuver.right);
    expect(step.etaSeconds, 720);
    expect(step.distanceLeftM, 4500);
  });

  test('distance in the text', () {
    final step = MapsNotificationParser.parse(
      title: 'Make a U-turn',
      text: '1.2 km',
      subText: '1 hr 5 min · 52 km',
    )!;
    expect(step.distanceToTurnM, 1200);
    expect(step.maneuver, Maneuver.uTurn);
    expect(step.etaSeconds, 3900);
    expect(step.distanceLeftM, 52000);
  });

  test('no-break spaces are read as spaces', () {
    final nbsp = String.fromCharCode(0xA0);
    final narrow = String.fromCharCode(0x202F);
    final step = MapsNotificationParser.parse(
      title: '300${nbsp}m',
      text: 'Turn left onto MG Road',
      subText: '12${narrow}min · 4.5${nbsp}km · 10:42 ETA',
    )!;
    expect(step.distanceToTurnM, 300);
    expect(step.maneuver, Maneuver.left);
    expect(step.etaSeconds, 720);
    expect(step.distanceLeftM, 4500);
  });

  test('current Maps takes the turn from the icon', () {
    final noIcon = MapsNotificationParser.parse(
      title: '40 m',
      text: 'Mohan Khoper Rd',
      subText: '17 min · 7.8 km · 11:27 PM ETA',
    )!;
    expect(noIcon.maneuver, Maneuver.straight);
    final step = MapsNotificationParser.parse(
      title: '40 m',
      text: 'Mohan Khoper Rd',
      subText: '17 min · 7.8 km · 11:27 PM ETA',
      iconManeuver: Maneuver.sharpLeft,
    )!;
    expect(step.maneuver, Maneuver.sharpLeft);
    expect(step.distanceToTurnM, 40);
    expect(step.instruction, 'Mohan Khoper Rd');
    expect(step.etaSeconds, 1020);
    expect(step.distanceLeftM, 7800);
  });

  test('a non-navigation notification is ignored', () {
    expect(
      MapsNotificationParser.parse(
        title: 'Location sharing',
        text: 'You are sharing',
        subText: null,
      ),
      isNull,
    );
  });

  test('direction in the other field and in a prefix', () {
    final s1 = MapsNotificationParser.parse(
      title: 'In 300 m',
      text: 'Main St',
      subText: '5 min · 2 km',
    )!;
    expect(s1.distanceToTurnM, 300);
    expect(s1.instruction, 'Main St');

    final s2 = MapsNotificationParser.parse(
      title: 'Turn left',
      text: 'Main St · 200 m',
      subText: null,
    )!;
    expect(s2.distanceToTurnM, 200);
    expect(s2.maneuver, Maneuver.left);

    final s3 = MapsNotificationParser.parse(
      title: '150 m · Turn right',
      text: 'MG Road',
      subText: null,
    )!;
    expect(s3.distanceToTurnM, 150);
    expect(s3.maneuver, Maneuver.right);

    final s4 = MapsNotificationParser.parse(
      title: 'Then 50 m, keep left',
      text: null,
      subText: null,
    )!;
    expect(s4.distanceToTurnM, 50);
    expect(s4.instruction, 'keep left');
    expect(s4.maneuver, Maneuver.forkLeft);

    expect(
      MapsNotificationParser.parse(
        title: 'Continue onto Ring Rd',
        text: '400 m · Left Bank',
        subText: null,
      )!.maneuver,
      Maneuver.straight,
    );
    expect(
      MapsNotificationParser.parse(
        title: 'NH48 bypass',
        text: 'Sector 15',
        subText: null,
      ),
      isNull,
    );
  });

  test('a departure heading without a distance', () {
    final step = MapsNotificationParser.parse(
      title: 'Head north on 2nd Cross Rd',
      text: null,
      subText: '12 min · 4.5 km · 10:42 ETA',
    )!;
    expect(step.maneuver, Maneuver.straight);
    expect(step.distanceToTurnM, 0);
    expect(step.distanceLeftM, 4500);
    expect(step.instruction, 'Head north on 2nd Cross Rd');
    expect(
      MapsNotificationParser.parse(
        title: 'Head north on 2nd Cross Rd',
        text: null,
        subText: null,
      ),
      isNull,
    );
  });
}
