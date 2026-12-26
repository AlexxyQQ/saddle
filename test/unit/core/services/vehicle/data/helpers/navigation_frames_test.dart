import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/helpers/navigation_frames.dart';
import 'package:saddle/core/services/vehicle/domain/entities/nav_step.dart';
import 'package:saddle/core/services/vehicle/domain/enums/maneuver.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';

void main() {
  String hex(List<int> frame) =>
      frame.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');

  String text(List<int> frame) =>
      ascii.decode(frame.sublist(2, 19)).replaceAll('\x00', '');

  NavStep step({
    required int toTurn,
    required Maneuver maneuver,
    int eta = 600,
    int left = 70000,
    String instruction = '',
    bool stopped = false,
  }) => NavStep(
    distanceToTurnM: toTurn,
    etaSeconds: eta,
    distanceLeftM: left,
    maneuver: maneuver,
    instruction: instruction,
    stopped: stopped,
  );

  group('standard layout', () {
    test('sends the direction text then the control frame', () {
      final frames = NavigationFrames.encode(
        model: VehicleModel.ntorqU812,
        step: step(
          toTurn: 300,
          maneuver: Maneuver.right,
          instruction: 'Turn right',
        ),
      );
      expect(
        hex(frames[0]),
        '5b 4f 54 75 72 6e 20 72 69 67 68 74 00 00 00 00 00 00 00 ff',
      );
      expect(
        hex(frames[1]),
        '5a 4e 01 2c 00 0a 01 11 70 0a 01 00 00 00 00 00 00 00 00 ff',
      );
    });

    test('shows the direction, not the street', () {
      final frames = NavigationFrames.encode(
        model: VehicleModel.ntorqU458,
        step: step(
          toTurn: 250,
          eta: 180,
          left: 1800,
          maneuver: Maneuver.sharpLeft,
          instruction: 'Mohan Khoper Rd',
        ),
      );
      expect(text(frames[0]), 'Sharp left');
      expect(frames[1][10], 1);
    });

    test('premium arrows use the hex quirk', () {
      final frames = NavigationFrames.encode(
        model: VehicleModel.ntorqU577Premium,
        step: step(toTurn: 300, maneuver: Maneuver.right),
      );
      expect(
        hex(frames[1]),
        '5a 4e 01 2c 00 0a 01 11 70 10 01 00 00 00 00 00 00 00 00 ff',
      );
    });

    test('every direction fits the display', () {
      for (final maneuver in Maneuver.values) {
        expect(maneuver.directionText.length, lessThanOrEqualTo(17));
      }
    });
  });

  group('SmartXonnect layout', () {
    List<List<int>> nav(
      Maneuver maneuver,
      int toTurn, {
      bool stopped = false,
    }) => NavigationFrames.encode(
      model: VehicleModel.ntorqSmartXonnect,
      step: step(
        toTurn: toTurn,
        eta: 120,
        left: 2000,
        maneuver: maneuver,
        stopped: stopped,
      ),
    );
    int stage(List<List<int>> frames) => frames[0][14];
    int code(List<List<int>> frames) => frames[0][9];

    test('sends control first, then text', () {
      final frames = NavigationFrames.encode(
        model: VehicleModel.ntorqSmartXonnect,
        step: step(
          toTurn: 310,
          left: 3300,
          maneuver: Maneuver.left,
          instruction: 'Mohan Khoper Rd',
        ),
      );
      expect(frames, hasLength(2));
      expect(
        hex(frames[0]),
        '5a 4e 01 2c 00 0a 00 0c e4 00 01 01 00 00 01 00 00 00 00 ff',
      );
      expect(
        hex(frames[1]),
        '5b 4f 54 75 72 6e 20 6c 65 66 74 00 00 00 00 00 00 00 00 ff',
      );
    });

    test('stage follows the distance', () {
      expect(stage(nav(Maneuver.sharpLeft, 50)), 1);
      expect(code(nav(Maneuver.sharpLeft, 50)), 1);
      expect(stage(nav(Maneuver.right, 40)), 1);
      expect(stage(nav(Maneuver.sharpLeft, 0)), 3);
      expect(stage(nav(Maneuver.right, 0)), 4);
      expect(stage(nav(Maneuver.uTurn, 30)), 1);
      expect(code(nav(Maneuver.uTurn, 30)), 6);
    });

    test('arrow codes', () {
      expect(code(nav(Maneuver.right, 300)), 3);
      expect(code(nav(Maneuver.sharpRight, 300)), 4);
      expect(stage(nav(Maneuver.slightRight, 600)), 1);
      expect(code(nav(Maneuver.slightRight, 600)), 5);
      expect(code(nav(Maneuver.forkRight, 600)), 16);
      expect(code(nav(Maneuver.forkLeft, 600)), 15);
      expect(code(nav(Maneuver.destination, 600)), 8);
      expect(code(nav(Maneuver.roundabout, 600)), 68);
      expect(code(nav(Maneuver.roundaboutLeft, 600)), 66);
      expect(code(nav(Maneuver.roundaboutRight, 600)), 70);
    });

    test('far turns and straight keep to the road', () {
      final far = nav(Maneuver.right, 1500);
      expect(stage(far), 5);
      expect(code(far), 7);
      expect(text(far[1]), NavigationFrames.stayOnRoad);
      final straight = nav(Maneuver.straight, 200);
      expect(stage(straight), 5);
      expect(code(straight), 7);
    });

    test('arrival and cancelled routes', () {
      final arrived = nav(Maneuver.destination, 20, stopped: true);
      expect(stage(arrived), 8);
      expect(arrived[0][2], 0);
      expect(arrived[0][3], 0);
      expect(text(arrived[1]), NavigationFrames.arrived);
      expect(nav(Maneuver.left, 200, stopped: true), isEmpty);
    });

    test('a 0 m straight step shows the route left', () {
      final frames = nav(Maneuver.straight, 0);
      expect(frames[0][2] << 8 | frames[0][3], 2000);
    });

    test('distance is rounded like stock', () {
      expect(NavigationFrames.smartXonnectDistance(meters: 12), 10);
      expect(NavigationFrames.smartXonnectDistance(meters: 23), 25);
      expect(NavigationFrames.smartXonnectDistance(meters: 330), 350);
    });

    test('the Raider sends raw arrows until the cluster says it is an LCD', () {
      final frames = NavigationFrames.encode(
        model: VehicleModel.raider,
        step: step(toTurn: 300, maneuver: Maneuver.right),
      );
      expect(
        hex(frames[0]),
        '5a 4e 01 2c 00 0a 01 11 70 03 01 01 00 00 01 00 00 00 00 ff',
      );
      expect(text(frames[1]), 'Turn right');
    });

    test('the Raider LCD keeps its own arrow table', () {
      final frames = NavigationFrames.encode(
        model: VehicleModel.raider,
        step: step(toTurn: 300, maneuver: Maneuver.right),
        vehicleModelCode: 0xE3,
      );
      expect(frames[0][9], 10);
      final tft = NavigationFrames.encode(
        model: VehicleModel.raider,
        step: step(toTurn: 300, maneuver: Maneuver.right),
        vehicleModelCode: 0x10,
      );
      expect(tft[0][9], 3);
    });
  });

  group('Apache layout', () {
    List<List<int>> nav(
      Maneuver maneuver,
      int toTurn, {
      int left = 5000,
      bool stopped = false,
    }) => NavigationFrames.encode(
      model: VehicleModel.apacheRr310,
      step: step(
        toTurn: toTurn,
        left: left,
        maneuver: maneuver,
        stopped: stopped,
      ),
    );

    test('control frame matches stock', () {
      final frames = NavigationFrames.encode(
        model: VehicleModel.apacheU449,
        step: step(toTurn: 300, maneuver: Maneuver.right),
      );
      expect(
        hex(frames[0]),
        '5a 4e 01 2c 00 0a 01 11 70 0a 01 01 00 00 01 00 00 00 00 ff',
      );
      expect(text(frames[1]), 'Turn right');
    });

    test('stages', () {
      expect(nav(Maneuver.left, 40)[0][14], 3);
      expect(nav(Maneuver.right, 40)[0][14], 4);
      expect(nav(Maneuver.left, 1500)[0][14], 5);
      expect(nav(Maneuver.left, 0)[0][3], 1);
      final arrived = nav(Maneuver.destination, 0, left: 10)[0];
      expect(arrived[9], NavigationFrames.apacheArrivedArrow);
      expect(arrived[11], 0);
    });

    test('a stopped route without arrival sends one cancel frame', () {
      final cancel = nav(Maneuver.left, 100, stopped: true);
      expect(cancel, hasLength(1));
      expect(
        hex(cancel[0]),
        '5a 4e 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 ff',
      );
    });

    test('the old stack Apache sends nothing when a route stops', () {
      final frames = NavigationFrames.encode(
        model: VehicleModel.apacheU449,
        step: step(toTurn: 100, maneuver: Maneuver.left, stopped: true),
      );
      expect(frames, isEmpty);
    });

    test('U796, U797 and N597 read the decimal table as hex', () {
      for (final model in [
        VehicleModel.apacheU796,
        VehicleModel.apacheU797,
        VehicleModel.apacheN597,
      ]) {
        final arrows = {
          for (final maneuver in [
            Maneuver.right,
            Maneuver.sharpRight,
            Maneuver.slightRight,
            Maneuver.uTurn,
            Maneuver.straight,
            Maneuver.roundabout,
            Maneuver.roundaboutLeft,
            Maneuver.roundaboutRight,
          ])
            maneuver: model.pictogram(maneuver: maneuver),
        };
        expect(arrows, {
          Maneuver.right: 0x10,
          Maneuver.sharpRight: 0x11,
          Maneuver.slightRight: 0x12,
          Maneuver.uTurn: 0x09,
          Maneuver.straight: 0x57,
          Maneuver.roundabout: 0x48,
          Maneuver.roundaboutLeft: 0x28,
          Maneuver.roundaboutRight: 0x32,
        }, reason: model.name);
      }
    });

    test('the 310s send raw numbers', () {
      for (final model in [
        VehicleModel.apacheRr310,
        VehicleModel.apacheRtr310,
      ]) {
        for (final maneuver in Maneuver.values) {
          expect(model.pictogram(maneuver: maneuver), maneuver.mappls);
        }
      }
    });
  });

  group('Ronin layout', () {
    test('uses the short codes', () {
      final frames = NavigationFrames.encode(
        model: VehicleModel.ronin,
        step: step(toTurn: 40, eta: 60, left: 500, maneuver: Maneuver.left),
      );
      expect(
        hex(frames[0]),
        '5a 4e 00 32 00 01 00 01 f4 00 01 01 00 00 03 00 00 00 00 ff',
      );
      final straight = NavigationFrames.encode(
        model: VehicleModel.ronin,
        step: step(
          toTurn: 2000,
          eta: 60,
          left: 5000,
          maneuver: Maneuver.straight,
        ),
      )[0];
      expect(straight[9], 7);
      expect(straight[14], 5);
    });
  });

  group('pictograms', () {
    test('model specific arrows', () {
      expect(
        VehicleModel.ntorqU577Premium.pictogram(maneuver: Maneuver.right),
        0x10,
      );
      expect(
        VehicleModel.ntorqU577Premium.pictogram(maneuver: Maneuver.straight),
        0x57,
      );
      expect(VehicleModel.raider.pictogram(maneuver: Maneuver.forkLeft), 15);
      expect(VehicleModel.raider.pictogram(maneuver: Maneuver.uTurn), 6);
      expect(
        VehicleModel.raider.pictogram(
          maneuver: Maneuver.forkLeft,
          vehicleModelCode: VehicleModel.lcdClusterModelCode,
        ),
        2,
      );
      expect(
        VehicleModel.raider.pictogram(
          maneuver: Maneuver.uTurn,
          vehicleModelCode: VehicleModel.lcdClusterModelCode,
        ),
        9,
      );
      expect(VehicleModel.apacheU449.pictogram(maneuver: Maneuver.uTurn), 9);
      expect(VehicleModel.ronin.pictogram(maneuver: Maneuver.slightLeft), 15);
      expect(VehicleModel.ronin.pictogram(maneuver: Maneuver.uTurn), 41);
      expect(VehicleModel.ronin.pictogram(maneuver: Maneuver.roundabout), 68);
    });

    test('Jupiter and Zest tables', () {
      for (final maneuver in Maneuver.values) {
        expect(
          VehicleModel.jupiterU279.pictogram(maneuver: maneuver),
          maneuver.mappls,
        );
        expect(
          VehicleModel.zestU714.pictogram(maneuver: maneuver),
          maneuver.mappls,
        );
        expect(
          VehicleModel.jupiterU566.pictogram(maneuver: maneuver),
          VehicleModel.ntorqU577Premium.pictogram(maneuver: maneuver),
        );
        expect(
          VehicleModel.jupiterU408.pictogram(maneuver: maneuver),
          VehicleModel.ntorqSmartXonnect.pictogram(maneuver: maneuver),
        );
      }
    });
  });

  test('repeat key ignores small distance changes and eta', () {
    final a = step(toTurn: 310, eta: 100, maneuver: Maneuver.left);
    final b = step(toTurn: 320, eta: 90, maneuver: Maneuver.left);
    final c = step(toTurn: 200, maneuver: Maneuver.left);
    expect(
      NavigationFrames.repeatKey(step: a),
      NavigationFrames.repeatKey(step: b),
    );
    expect(
      NavigationFrames.repeatKey(step: a),
      isNot(NavigationFrames.repeatKey(step: c)),
    );
  });
}
