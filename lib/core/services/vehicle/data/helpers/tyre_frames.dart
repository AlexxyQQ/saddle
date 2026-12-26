import '../../domain/entities/tyre_reading.dart';
import '../../domain/entities/vehicle_telemetry.dart';
import '../../domain/enums/vehicle_model.dart';

abstract final class TyreFrames {
  static const int _minLength = 14;
  static const int _wheelMask = 0x20;
  static const int _pressureHighMask = 0x0F;

  static VehicleTelemetry merge({
    required VehicleTelemetry current,
    required List<int> frame,
    required VehicleModel model,
  }) {
    if (!model.capabilities.tyrePressure || frame.length < _minLength) {
      return current;
    }
    final reading = TyreReading(
      pressureTenths: (frame[12] & _pressureHighMask) << 8 | frame[13] & 0xFF,
      temperatureRaw: frame[11] & 0xFF,
      batteryRaw: frame[10] & 0xFF,
    );
    return frame[12] & _wheelMask == 0
        ? current.copyWith(frontTyre: reading)
        : current.copyWith(rearTyre: reading);
  }
}
