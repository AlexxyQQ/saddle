import 'dart:math' as math;

import '../../domain/entities/nav_step.dart';
import '../../domain/enums/maneuver.dart';
import '../../domain/enums/vehicle_family.dart';
import '../../domain/enums/vehicle_model.dart';
import '../../domain/enums/vehicle_nav_layout.dart';
import 'frame_builder.dart';
import 'frame_ids.dart';

abstract final class NavigationFrames {
  static const String stayOnRoad = 'STAY SAME RD';
  static const String arrived = 'You Arrived';
  static const int apacheArrivedArrow = 34;
  static const int _roninStraight = 7;
  static const int _nearTurnM = 65;
  static const int _farTurnM = 1000;

  static List<List<int>> encode({
    required VehicleModel model,
    required NavStep step,
    int? vehicleModelCode,
  }) => switch (model.family.navLayout) {
    VehicleNavLayout.smartXonnect => _smartXonnect(
      model: model,
      step: step,
      modelCode: vehicleModelCode,
    ),
    VehicleNavLayout.apache => _apache(
      model: model,
      step: step,
      modelCode: vehicleModelCode,
    ),
    VehicleNavLayout.ronin => _ronin(
      model: model,
      step: step,
      modelCode: vehicleModelCode,
    ),
    VehicleNavLayout.standard => _standard(
      model: model,
      step: step,
      modelCode: vehicleModelCode,
    ),
  };

  static int smartXonnectDistance({required int meters}) =>
      meters < 25 ? (meters / 5).round() * 5 : (meters / 50).round() * 50;

  static (Maneuver, int, String, bool) repeatKey({required NavStep step}) => (
    step.maneuver,
    smartXonnectDistance(meters: math.max(0, step.distanceToTurnM)),
    step.instruction,
    step.stopped,
  );

  static List<List<int>> _standard({
    required VehicleModel model,
    required NavStep step,
    required int? modelCode,
  }) {
    final dist = step.distanceToTurnM >= 0xFFFF
        ? 0xFFFF
        : math.max(0, step.distanceToTurnM);
    final navOff = step.stopped && model.family != VehicleFamily.iqube;
    return [
      _text(value: step.maneuver.directionText, max: FrameBuilder.textMax),
      _control(
        payload: [
          ..._head(dist: dist, step: step),
          model.pictogram(maneuver: step.maneuver, vehicleModelCode: modelCode),
          1,
          if (navOff) 0xFF else 0,
        ],
      ),
    ];
  }

  static List<List<int>> _smartXonnect({
    required VehicleModel model,
    required NavStep step,
    required int? modelCode,
  }) {
    final done = step.stopped;
    if (done && step.maneuver != Maneuver.destination) {
      return const [];
    }
    final toTurn = math.max(0, step.distanceToTurnM);
    final shown = toTurn == 0 && step.maneuver == Maneuver.straight
        ? math.max(step.distanceLeftM, 50)
        : toTurn;
    final d = done ? 0 : smartXonnectDistance(meters: shown);
    final straight = model.pictogram(
      maneuver: Maneuver.straight,
      vehicleModelCode: modelCode,
    );
    var code = model.pictogram(
      maneuver: step.maneuver,
      vehicleModelCode: modelCode,
    );
    var text = step.maneuver.directionText;
    final lines = text.length > FrameBuilder.textMax ? 2 : 1;
    final int stage;
    if (done) {
      stage = 8;
      text = arrived;
    } else if (step.maneuver == Maneuver.straight || d > _farTurnM) {
      stage = 5;
      code = straight;
      text = stayOnRoad;
    } else if (d == 0) {
      stage = _turnStage(maneuver: step.maneuver);
    } else {
      stage = 1;
    }
    return [
      _control(
        payload: [
          ..._head(dist: math.min(d, 0xFFFF), step: step),
          code,
          lines,
          1,
          0,
          0,
          stage,
        ],
      ),
      _text(value: text, max: FrameBuilder.textMax),
    ];
  }

  static List<List<int>> _apache({
    required VehicleModel model,
    required NavStep step,
    required int? modelCode,
  }) {
    final done = step.stopped || step.distanceLeftM <= 20;
    if (step.stopped && step.maneuver != Maneuver.destination) {
      return model.isOldStackApache ? const [] : [_control(payload: const [])];
    }
    final clamped = step.distanceToTurnM.clamp(0, 0xFFFF);
    final d = clamped == 0 ? 1 : clamped;
    var text = step.maneuver.directionText;
    var arrow = model.pictogram(
      maneuver: step.maneuver,
      vehicleModelCode: modelCode,
    );
    final int prefix;
    if (done) {
      text = arrived;
      arrow = apacheArrivedArrow;
      prefix = 0;
    } else if (step.maneuver == Maneuver.straight || d >= _farTurnM) {
      text = stayOnRoad;
      prefix = 5;
    } else if (d < _nearTurnM) {
      prefix = _turnStage(maneuver: step.maneuver);
    } else {
      prefix = 1;
    }
    return [
      _control(
        payload: [
          ..._head(dist: d, step: step),
          arrow,
          if (text.length > FrameBuilder.textMax) 2 else 1,
          if (done) 0 else 1,
          0,
          0,
          prefix,
        ],
      ),
      _text(value: text, max: FrameBuilder.textMax - 1),
    ];
  }

  static List<List<int>> _ronin({
    required VehicleModel model,
    required NavStep step,
    required int? modelCode,
  }) {
    if (step.stopped && step.maneuver != Maneuver.destination) {
      return const [];
    }
    final d = step.stopped
        ? 0
        : (math.max(0, step.distanceToTurnM) / 50).round() * 50;
    var text = step.maneuver.directionText;
    var code = model.pictogram(
      maneuver: step.maneuver,
      vehicleModelCode: modelCode,
    );
    final int stage;
    if (step.stopped) {
      text = arrived;
      stage = 8;
    } else if (step.maneuver == Maneuver.straight || d > _farTurnM) {
      text = stayOnRoad;
      code = _roninStraight;
      stage = 5;
    } else if (d < _nearTurnM) {
      stage = _turnStage(maneuver: step.maneuver);
    } else {
      stage = 1;
    }
    return [
      _control(
        payload: [
          ..._head(dist: math.min(d, 0xFFFF), step: step),
          code,
          if (text.length > FrameBuilder.textMax) 2 else 1,
          1,
          0,
          0,
          stage,
        ],
      ),
      _text(value: text, max: FrameBuilder.textMax - 1),
    ];
  }

  static int _turnStage({required Maneuver maneuver}) => maneuver.towardsLeft
      ? 3
      : maneuver.towardsRight
      ? 4
      : 1;

  static List<int> _head({required int dist, required NavStep step}) {
    final eta = (step.etaSeconds ~/ 60).clamp(0, 0xFFFF);
    final left = step.distanceLeftM.clamp(0, 0xFFFFFF);
    return [dist >> 8, dist, eta >> 8, eta, left >> 16, left >> 8, left];
  }

  static List<int> _control({required List<int> payload}) => FrameBuilder.frame(
    start: FrameIds.navStart,
    did: FrameIds.navControl,
    payload: payload,
  );

  static List<int> _text({required String value, required int max}) =>
      FrameBuilder.frame(
        start: FrameIds.start,
        did: FrameIds.navText,
        payload:
            (value.length > max ? value.substring(0, max) : value).codeUnits,
      );
}
