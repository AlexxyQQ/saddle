import '../../domain/enums/ancs_command.dart';
import '../../domain/enums/vehicle_model.dart';
import '../../domain/enums/vehicle_series.dart';
import 'frame_builder.dart';
import 'frame_ids.dart';

abstract final class ClusterControlFrames {
  static const int minLevel = 1;
  static const int maxLevel = 5;
  static const int defaultLevel = 5;
  static const List<int> _defaultCodes = [1, 2, 3, 4, 5];
  static const List<int> _u716Codes = [2, 4, 6, 8, 10];
  static const List<int> _u577Codes = [3, 4, 6, 8, 10];
  static const int _apacheSelector = 5;
  static const int _jupiterSelector = 9;
  static const int _u566Selector = 7;
  static const int _flagOn = 1;

  static List<int>? brightness({
    required VehicleModel model,
    required int level,
    required bool autoTurnSignalCutoff,
    required DateTime now,
  }) {
    if (!model.capabilities.brightness) {
      return null;
    }
    final isApache = model.series == VehicleSeries.apache;
    final isU566 = model == VehicleModel.jupiterU566;
    return FrameBuilder.frame(
      start: FrameIds.navStart,
      did: FrameIds.clusterControl,
      payload: [
        _code(model: model, level: level),
        isApache
            ? _apacheSelector
            : isU566
            ? _u566Selector
            : _jupiterSelector,
        0,
        isU566 ? 0 : 2,
        if (autoTurnSignalCutoff) _flagOn else 0,
        0,
        0,
        now.day,
        now.month - 1,
        now.year,
        _flagOn,
        _flagOn,
        0,
      ],
    );
  }

  static List<int>? ancs({
    required VehicleModel model,
    required int level,
    required AncsCommand command,
  }) {
    if (!model.capabilities.ancsControl) {
      return null;
    }
    return FrameBuilder.frame(
      start: FrameIds.navStart,
      did: FrameIds.clusterControl,
      payload: [
        _code(model: model, level: level),
        ...List<int>.filled(9, 0),
        _flagOn,
        _flagOn,
        command.code,
      ],
    );
  }

  static int _code({required VehicleModel model, required int level}) {
    final index = level.clamp(minLevel, maxLevel) - 1;
    return switch (model) {
      VehicleModel.ntorqU716 => _u716Codes[index],
      VehicleModel.ntorqU577Base ||
      VehicleModel.ntorqU577Premium => _u577Codes[index],
      _ => _defaultCodes[index],
    };
  }
}
