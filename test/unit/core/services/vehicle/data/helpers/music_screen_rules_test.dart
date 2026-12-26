import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/helpers/music_screen_rules.dart';
import 'package:saddle/core/services/vehicle/domain/enums/display_pin.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';

void main() {
  test('sendsArtist excludes Apache 310 and unsupported models', () {
    expect(
      MusicScreenRules.sendsArtist(model: VehicleModel.jupiterU279),
      isTrue,
    );
    expect(
      MusicScreenRules.sendsArtist(model: VehicleModel.ntorqU577Premium),
      isTrue,
    );
    expect(
      MusicScreenRules.sendsArtist(model: VehicleModel.apacheN597),
      isTrue,
    );
    expect(
      MusicScreenRules.sendsArtist(model: VehicleModel.apacheRr310),
      isFalse,
    );
    expect(
      MusicScreenRules.sendsArtist(model: VehicleModel.apacheRtr310),
      isFalse,
    );
    expect(MusicScreenRules.sendsArtist(model: VehicleModel.raider), isFalse);
  });

  test('artist owns line two only when unpinned or pinned to music', () {
    expect(
      MusicScreenRules.artistOwnsLineTwo(
        model: VehicleModel.jupiterU279,
        pin: DisplayPin.off,
      ),
      isTrue,
    );
    expect(
      MusicScreenRules.artistOwnsLineTwo(
        model: VehicleModel.jupiterU279,
        pin: DisplayPin.music,
      ),
      isTrue,
    );
    for (final pin in DisplayPin.values.where(
      (p) => p != DisplayPin.off && p != DisplayPin.music,
    )) {
      expect(
        MusicScreenRules.artistOwnsLineTwo(
          model: VehicleModel.jupiterU279,
          pin: pin,
        ),
        isFalse,
        reason: pin.name,
      );
    }
    expect(
      MusicScreenRules.artistOwnsLineTwo(
        model: VehicleModel.apacheRtr310,
        pin: DisplayPin.off,
      ),
      isFalse,
    );
  });
}
