import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/presentation/map/enums/ride_basemap.dart';
import '../../../../../core/presentation/map/models/ride_map_viewport.dart';
import '../../../../../core/presentation/map/views/widgets/widgets_exports.dart';
import '../../../domain/entities/ride_stop.dart';
import '../../../domain/entities/route_point.dart';
import '../../formatters/ride_format.dart';
import '../../formatters/route_speed_palette.dart';
import '../../models/ride_replay_frame.dart';
import 'ride_replay_marker.dart';
import 'ride_replay_path.dart';

class RideRouteCanvas extends StatelessWidget {
  const RideRouteCanvas({
    required this.route,
    required this.stops,
    required this.palette,
    required this.controller,
    required this.frame,
    required this.replaying,
    required this.locale,
    required this.onMapEvent,
    super.key,
  });

  static const double lineWidth = 5;
  static const double travelledWidth = 6;
  static const double fadedAlpha = 0.35;
  static const double stopSize = 28;
  static const double initialZoom = 15;

  final List<RoutePoint> route;
  final List<RideStop> stops;
  final RouteSpeedPalette palette;
  final MapController controller;
  final ValueListenable<RideReplayFrame?> frame;
  final bool replaying;
  final String locale;
  final void Function(MapEvent event) onMapEvent;

  @override
  Widget build(BuildContext context) {
    final colors = SaddleColors.of(context);
    final points = [
      for (final point in route) LatLng(point.latitude, point.longitude),
    ];
    final viewport = RideMapViewport.around(points: points);
    return LayoutBuilder(
      builder: (context, constraints) {
        final minZoom = viewport.minZoom(
          width: constraints.maxWidth,
          height: constraints.maxHeight,
        );
        return FlutterMap(
          mapController: controller,
          options: MapOptions(
            initialCenter: points.first,
            initialZoom: initialZoom,
            minZoom: minZoom,
            maxZoom: RideMapViewport.maxZoom,
            cameraConstraint: CameraConstraint.containCenter(
              bounds: viewport.limit,
            ),
            backgroundColor: RideBasemap.of(
              brightness: Theme.of(context).brightness,
            ).background,
            onMapEvent: onMapEvent,
            initialCameraFit: points.length > 1
                ? CameraFit.bounds(
                    bounds: viewport.content,
                    padding: const EdgeInsets.all(RideMapViewport.fitPadding),
                    maxZoom: RideMapViewport.fitMaxZoom,
                  )
                : null,
          ),
          children: [
            const RideTileLayer(),
            PolylineLayer(
              key: const Key('ride_route_line'),
              polylines: [
                for (final segment in palette.segments(route: route))
                  Polyline(
                    points: segment.points,
                    color: replaying
                        ? segment.color.withValues(alpha: fadedAlpha)
                        : segment.color,
                    strokeWidth: lineWidth,
                  ),
              ],
            ),
            RideReplayPath(
              frame: frame,
              palette: palette,
              width: travelledWidth,
            ),
            MarkerLayer(
              markers: [
                for (final stop in stops)
                  Marker(
                    key: Key('ride_route_stop_${stop.start}'),
                    point: LatLng(stop.latitude, stop.longitude),
                    width: stopSize,
                    height: stopSize,
                    child: Tooltip(
                      message: LocaleKeys.features_analytics_routeStop.tr(
                        args: [RideFormat.duration(seconds: stop.durationS)],
                      ),
                      child: Icon(
                        Icons.pause_circle_filled_rounded,
                        color: colors.warning,
                        size: stopSize,
                      ),
                    ),
                  ),
                Marker(
                  point: points.first,
                  child: Icon(
                    Icons.trip_origin_rounded,
                    color: colors.accent,
                    size: SaddleSpacing.lg,
                  ),
                ),
                Marker(
                  point: points.last,
                  child: Icon(Icons.location_on, color: colors.accent),
                ),
              ],
            ),
            RideReplayMarker(frame: frame, locale: locale),
            const RideMapAttribution(),
          ],
        );
      },
    );
  }
}
