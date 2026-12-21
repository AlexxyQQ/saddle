import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../controllers/ride_replay_clock.dart';
import '../../formatters/replay_format.dart';
import 'ride_replay_speed_menu.dart';

class RideReplayControls extends StatefulWidget {
  const RideReplayControls({
    required this.clock,
    required this.following,
    required this.onFollowChanged,
    super.key,
  });

  final RideReplayClock clock;
  final bool following;
  final ValueChanged<bool> onFollowChanged;

  @override
  State<RideReplayControls> createState() => _RideReplayControlsState();
}

class _RideReplayControlsState extends State<RideReplayControls> {
  bool _resume = false;

  void _scrubStart(double value) {
    _resume = widget.clock.playing;
    widget.clock.pause();
  }

  void _scrubEnd(double value) {
    if (_resume && !widget.clock.finished) {
      widget.clock.play();
    }
    _resume = false;
  }

  @override
  Widget build(BuildContext context) {
    final clock = widget.clock;
    final c = SaddleColors.of(context);
    return ListenableBuilder(
      listenable: clock,
      builder: (context, _) {
        final (icon, label) = clock.playing
            ? (Icons.pause, LocaleKeys.features_analytics_pauseRide.tr())
            : clock.finished
            ? (Icons.replay, LocaleKeys.features_analytics_replayRestart.tr())
            : (Icons.play_arrow, LocaleKeys.features_analytics_playRide.tr());
        final position = ReplayFormat.position(
          elapsedMs: clock.elapsedMs,
          durationMs: clock.durationMs,
        );
        return Column(
          key: const Key('ride_replay_controls'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Semantics(
                  identifier: 'ride_playback_toggle',
                  child: SaddleIconButton(
                    key: const Key('ride_playback_toggle'),
                    icon: icon,
                    semanticLabel: label,
                    onPressed: clock.toggle,
                  ),
                ),
                Expanded(
                  child: MergeSemantics(
                    child: Semantics(
                      identifier: 'ride_playback_scrubber',
                      label: LocaleKeys.features_analytics_replayPosition.tr(),
                      child: Slider(
                        key: const Key('ride_playback_scrubber'),
                        value: clock.elapsedMs.toDouble(),
                        max: clock.durationMs.toDouble(),
                        semanticFormatterCallback: (value) =>
                            ReplayFormat.position(
                              elapsedMs: value.round(),
                              durationMs: clock.durationMs,
                            ),
                        onChangeStart: _scrubStart,
                        onChanged: (value) =>
                            clock.seek(elapsedMs: value.round()),
                        onChangeEnd: _scrubEnd,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Row(
              spacing: SaddleSpacing.xs,
              children: [
                Expanded(
                  child: Text(
                    position,
                    key: const Key('ride_playback_time'),
                    style: SaddleType.of(
                      context,
                    ).caption.copyWith(color: c.inkSecondary),
                  ),
                ),
                RideReplaySpeedMenu(
                  speed: clock.speed,
                  onSelected: (speed) => clock.changeSpeed(speed: speed),
                ),
                Semantics(
                  identifier: 'ride_playback_follow',
                  toggled: widget.following,
                  child: SaddleIconButton(
                    key: const Key('ride_playback_follow'),
                    icon: widget.following
                        ? Icons.my_location_rounded
                        : Icons.location_searching_rounded,
                    iconColor: widget.following ? c.accent : null,
                    semanticLabel: LocaleKeys.features_analytics_replayFollow
                        .tr(),
                    onPressed: () => widget.onFollowChanged(!widget.following),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
