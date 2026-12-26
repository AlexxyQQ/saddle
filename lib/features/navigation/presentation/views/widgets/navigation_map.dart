import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/presentation/map/enums/ride_basemap.dart';
import '../../../../../core/presentation/map/models/ride_map_viewport.dart';
import '../../../../../core/presentation/map/views/widgets/widgets_exports.dart';
import '../../../domain/entities/geo_point.dart';
import '../../formatters/geo_point_map.dart';

class NavigationMap extends StatefulWidget {
  const NavigationMap({
    required this.shape,
    required this.onLongPress,
    this.center,
    this.position,
    this.destination,
    this.pin,
    this.follow = false,
    super.key,
  });

  static const double lineWidth = 6;
  static const double markerSize = 36;
  static const double dotSize = 20;
  static const double dotBorder = 3;
  static const double followZoom = 16;
  static const double centerZoom = 14;
  static const double worldZoom = 2;
  static const double recenterGap = 12;

  final List<GeoPoint> shape;
  final GeoPoint? center;
  final GeoPoint? position;
  final GeoPoint? destination;
  final GeoPoint? pin;
  final bool follow;
  final ValueChanged<GeoPoint> onLongPress;

  @override
  State<NavigationMap> createState() => _NavigationMapState();
}

class _NavigationMapState extends State<NavigationMap> {
  final _controller = MapController();
  late bool _following = widget.follow;

  void _onMapEvent(MapEvent event) {
    if (_following &&
        event is MapEventMoveStart &&
        event.source == MapEventSource.dragStart) {
      setState(() => _following = false);
    }
  }

  void _recenter() {
    final position = widget.position;
    if (position == null) {
      return;
    }
    setState(() => _following = true);
    _controller.move(
      position.latLng,
      math.max(_controller.camera.zoom, NavigationMap.followZoom),
    );
  }

  @override
  void didUpdateWidget(NavigationMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.follow != oldWidget.follow) {
      _following = widget.follow;
    }
    final position = widget.position;
    if (_following && position != null && position != oldWidget.position) {
      _controller.move(
        position.latLng,
        math.max(_controller.camera.zoom, NavigationMap.followZoom),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final points = [for (final point in widget.shape) point.latLng];
    final start = widget.position ?? widget.center;
    final fit = points.length > 1 && !_following;
    final destination = widget.destination ?? widget.pin;
    return Semantics(
      label: LocaleKeys.features_navigation_mapLabel.tr(),
      container: true,
      child: Stack(
        key: const Key('navigation_map'),
        fit: StackFit.expand,
        children: [
          FlutterMap(
            mapController: _controller,
            options: MapOptions(
              initialCenter: start == null ? const LatLng(0, 0) : start.latLng,
              initialZoom: start == null
                  ? NavigationMap.worldZoom
                  : _following
                  ? NavigationMap.followZoom
                  : NavigationMap.centerZoom,
              maxZoom: RideMapViewport.maxZoom,
              backgroundColor: RideBasemap.of(
                brightness: Theme.of(context).brightness,
              ).background,
              onMapEvent: _onMapEvent,
              onLongPress: (_, point) => widget.onLongPress(
                GeoPoint(latitude: point.latitude, longitude: point.longitude),
              ),
              initialCameraFit: fit
                  ? CameraFit.bounds(
                      bounds: LatLngBounds.fromPoints(points),
                      padding: const EdgeInsets.all(RideMapViewport.fitPadding),
                      maxZoom: RideMapViewport.fitMaxZoom,
                    )
                  : null,
            ),
            children: [
              const RideTileLayer(),
              if (points.length > 1)
                PolylineLayer(
                  key: const Key('navigation_route_line'),
                  polylines: [
                    Polyline(
                      points: points,
                      color: c.accent,
                      strokeWidth: NavigationMap.lineWidth,
                      borderColor: c.canvas,
                      borderStrokeWidth: 1,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  if (destination != null)
                    Marker(
                      key: const Key('navigation_destination_marker'),
                      point: destination.latLng,
                      width: NavigationMap.markerSize,
                      height: NavigationMap.markerSize,
                      alignment: Alignment.topCenter,
                      child: Icon(
                        Icons.location_on,
                        color: c.accent,
                        size: NavigationMap.markerSize,
                      ),
                    ),
                  if (widget.position case final position?)
                    Marker(
                      key: const Key('navigation_position_marker'),
                      point: position.latLng,
                      width: NavigationMap.dotSize,
                      height: NavigationMap.dotSize,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.accent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: c.canvas,
                            width: NavigationMap.dotBorder,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const RideMapAttribution(),
            ],
          ),
          if (widget.follow && !_following)
            Positioned(
              left: NavigationMap.recenterGap,
              bottom: NavigationMap.recenterGap,
              child: Semantics(
                identifier: 'navigation_recenter',
                child: SaddleIconButton(
                  key: const Key('navigation_recenter'),
                  icon: Icons.my_location_rounded,
                  semanticLabel: LocaleKeys
                      .features_navigation_guidance_recenter
                      .tr(),
                  onPressed: _recenter,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
