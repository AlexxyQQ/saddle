import '../../domain/enums/display_pin.dart';
import '../../domain/enums/vehicle_model.dart';

abstract final class MusicScreenRules {
  static bool sendsArtist({required VehicleModel model}) =>
      model.capabilities.musicLayout.supported && !model.isApache310;

  static bool artistOwnsLineTwo({
    required VehicleModel model,
    required DisplayPin pin,
  }) =>
      sendsArtist(model: model) &&
      (pin == DisplayPin.off || pin == DisplayPin.music);
}
