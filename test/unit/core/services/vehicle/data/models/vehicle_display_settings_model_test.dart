import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/models/vehicle_display_settings_model.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_display_settings.dart';
import 'package:saddle/core/services/vehicle/domain/enums/display_pin.dart';

void main() {
  DisplayPin read(Map<String, dynamic> json) =>
      VehicleDisplaySettingsModel.fromJson(json).toEntity().pinnedDisplay;

  test('nothing is pinned for existing settings', () {
    expect(read({}), DisplayPin.off);
  });

  test('the old keep range switch reads as a pinned range', () {
    expect(read({'continuous_range': true}), DisplayPin.range);
  });

  test('an unknown pinned value reads as off', () {
    expect(read({'pinned_display': 'compass'}), DisplayPin.off);
  });

  test('the pinned value survives settings serialization', () {
    for (final pin in DisplayPin.values) {
      final model = VehicleDisplaySettingsModel.fromEntity(
        settings: VehicleDisplaySettings(pinnedDisplay: pin),
      );
      expect(read(model.toJson()), pin);
    }
  });
}
