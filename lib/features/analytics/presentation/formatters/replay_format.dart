import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../models/ride_replay_frame.dart';
import 'ride_format.dart';

abstract final class ReplayFormat {
  static String clock({required int ms}) {
    final totalSeconds = (ms < 0 ? 0 : ms) ~/ 1000;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:$seconds';
    }
    return '$minutes:$seconds';
  }

  static String position({required int elapsedMs, required int durationMs}) =>
      LocaleKeys.features_analytics_replayPositionValue.tr(
        namedArgs: {
          'elapsed': clock(ms: elapsedMs),
          'total': clock(ms: durationMs),
        },
      );

  static String marker({
    required RideReplayFrame frame,
    required String locale,
  }) => LocaleKeys.features_analytics_replayMarker.tr(
    args: [
      RideFormat.kmh(value: frame.speedKmh.round(), locale: locale),
      clock(ms: frame.elapsedMs),
    ],
  );
}
