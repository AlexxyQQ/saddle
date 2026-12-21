import 'dart:async';
import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/ride_sample.dart';
import '../../../domain/entities/ride_stop.dart';
import '../../../domain/entities/route_point.dart';
import '../../controllers/ride_replay_clock.dart';
import '../../formatters/route_speed_palette.dart';
import '../../models/ride_replay.dart';
import '../../models/ride_replay_frame.dart';
import 'ride_replay_controls.dart';
import 'ride_route_canvas.dart';
import 'ride_route_legend.dart';

class RideRouteMap extends StatefulWidget {
  const RideRouteMap({
    required this.route,
    required this.locale,
    this.samples = const [],
    this.stops = const [],
    this.distanceM,
    this.playback = false,
    super.key,
  });

  static const double height = 240;
  static const double playbackHeight = 320;
  static const double followZoom = 15;

  final List<RoutePoint> route;
  final List<RideSample> samples;
  final List<RideStop> stops;
  final double? distanceM;
  final String locale;
  final bool playback;

  @override
  State<RideRouteMap> createState() => _RideRouteMapState();
}

class _RideRouteMapState extends State<RideRouteMap>
    with SingleTickerProviderStateMixin {
  final _controller = MapController();
  final _frame = ValueNotifier<RideReplayFrame?>(null);
  late RideReplay _replay = RideReplay.from(
    route: widget.route,
    samples: widget.samples,
  );
  late final RideReplayClock _clock = RideReplayClock(
    durationMs: _replay.durationMs,
  );
  late final Ticker _ticker;
  int _tickedMs = 0;
  bool _stepped = false;
  bool _following = false;

  void _onClock() {
    if (_clock.playing && !_ticker.isActive) {
      _tickedMs = 0;
      unawaited(_ticker.start());
    } else if (!_clock.playing && _ticker.isActive) {
      _ticker.stop();
    }
    final wasReplaying = _frame.value != null;
    final frame = _clock.started
        ? _replay.at(elapsedMs: _clock.elapsedMs)
        : null;
    _frame.value = frame;
    if (_following && frame != null) {
      _controller.move(frame.position, _controller.camera.zoom);
    }
    if (wasReplaying != (frame != null)) {
      setState(() {});
    }
  }

  void _follow(bool following) {
    setState(() => _following = following);
    if (!following) {
      return;
    }
    _controller.move(
      _replay.at(elapsedMs: _clock.elapsedMs).position,
      math.max(_controller.camera.zoom, RideRouteMap.followZoom),
    );
  }

  void _onMapEvent(MapEvent event) {
    if (_following &&
        event is MapEventMoveStart &&
        event.source == MapEventSource.dragStart) {
      setState(() => _following = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final delta = elapsed.inMilliseconds - _tickedMs;
      _tickedMs = elapsed.inMilliseconds;
      _clock.advance(realMs: delta, stepped: _stepped);
    });
    _clock.addListener(_onClock);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stepped = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void didUpdateWidget(RideRouteMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (listEquals(oldWidget.route, widget.route) &&
        listEquals(oldWidget.samples, widget.samples)) {
      return;
    }
    _replay = RideReplay.from(route: widget.route, samples: widget.samples);
    _clock.reset(durationMs: _replay.durationMs);
    final before = oldWidget.route.lastOrNull;
    final after = widget.route.lastOrNull;
    if (before != null && after != null && before.t != after.t) {
      _controller.move(
        LatLng(after.latitude, after.longitude),
        _controller.camera.zoom,
      );
    }
  }

  @override
  void dispose() {
    _clock
      ..removeListener(_onClock)
      ..dispose();
    _ticker.dispose();
    _frame.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final route = widget.route;
    if (route.isEmpty) {
      return const SizedBox.shrink();
    }
    final palette = RouteSpeedPalette.of(
      colors: SaddleColors.of(context),
      route: route,
    );
    final replayable = widget.playback && _replay.playable;
    return Column(
      key: const Key('ride_route_map'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: SaddleSpacing.xs,
      children: [
        Semantics(
          label: LocaleKeys.features_analytics_routeMap.tr(),
          container: true,
          child: ClipRRect(
            borderRadius: SaddleRadii.mdAll,
            child: SizedBox(
              height: replayable
                  ? RideRouteMap.playbackHeight
                  : RideRouteMap.height,
              child: RideRouteCanvas(
                route: route,
                stops: widget.stops,
                palette: palette,
                controller: _controller,
                frame: _frame,
                replaying: _frame.value != null,
                locale: widget.locale,
                onMapEvent: _onMapEvent,
              ),
            ),
          ),
        ),
        if (replayable)
          RideReplayControls(
            clock: _clock,
            following: _following,
            onFollowChanged: _follow,
          ),
        RideRouteLegend(
          palette: palette,
          stops: widget.stops.length,
          distanceM: widget.distanceM,
          locale: widget.locale,
        ),
      ],
    );
  }
}
