import '../../domain/enums/vehicle_model.dart';
import '../../domain/enums/vehicle_warning.dart';

abstract final class WarningFrames {
  static const int _stateIndex = 3;
  static const int _killIndex = 6;
  static const int _lampIndex = 13;
  static const int _minLength = 14;

  static Set<VehicleWarning>? decode({
    required List<int> frame,
    required VehicleModel model,
  }) {
    if (!model.capabilities.warningLamps || frame.length < _minLength) {
      return null;
    }
    bool bit(int index, int position) =>
        (frame[index] >> (position - 1)) & 1 == 1;
    final lamps = model.isApache310
        ? const <VehicleWarning, bool>{}
        : {
            VehicleWarning.killSwitch: bit(_killIndex, 1),
            VehicleWarning.neutral: bit(_lampIndex, 1),
            VehicleWarning.highBeam: bit(_lampIndex, 4),
            VehicleWarning.engineLamp: bit(_lampIndex, 5),
            VehicleWarning.absLamp: bit(_lampIndex, 6),
            VehicleWarning.lowFuel: bit(_lampIndex, 8),
          };
    return {
      if (bit(_stateIndex, 7)) VehicleWarning.sideStand,
      for (final entry in lamps.entries)
        if (entry.value) entry.key,
    };
  }
}
