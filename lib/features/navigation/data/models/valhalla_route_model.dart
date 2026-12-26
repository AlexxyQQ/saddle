import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/geo_point.dart';
import '../../domain/entities/nav_route.dart';
import '../../domain/entities/route_maneuver.dart';
import '../../domain/helpers/polyline_decoder.dart';
import '../../domain/helpers/route_geometry.dart';
import '../helpers/valhalla_maneuvers.dart';
import 'valhalla_maneuver_model.dart';

part 'valhalla_route_model.freezed.dart';
part 'valhalla_route_model.g.dart';

@freezed
abstract class ValhallaRouteModel with _$ValhallaRouteModel {
  const ValhallaRouteModel._();

  const factory ValhallaRouteModel({
    required String shape,
    required List<ValhallaManeuverModel> maneuvers,
    @JsonKey(name: 'length') required double lengthKm,
    @JsonKey(name: 'time') required double timeS,
  }) = _ValhallaRouteModel;

  factory ValhallaRouteModel.fromJson(Map<String, dynamic> json) =>
      _$ValhallaRouteModelFromJson(json);

  factory ValhallaRouteModel.fromResponse(Map<String, dynamic> json) {
    final trip = json['trip'] as Map<String, dynamic>;
    final summary = trip['summary'] as Map<String, dynamic>;
    final leg = (trip['legs'] as List<dynamic>).first as Map<String, dynamic>;
    return ValhallaRouteModel.fromJson({...summary, ...leg});
  }

  NavRoute toEntity() {
    final List<GeoPoint> points;
    try {
      points = PolylineDecoder.decode(encoded: shape);
    } on FormatException catch (error) {
      throw ParseException(debugMessage: 'Route shape', cause: error);
    }
    if (points.length < 2) {
      throw const ParseException(debugMessage: 'Route shape too short');
    }
    return NavRoute(
      shape: points,
      maneuvers: [
        for (final item in maneuvers)
          RouteManeuver(
            maneuver: ValhallaManeuvers.map(
              type: item.type,
              roundaboutTurn: item.type == ValhallaManeuvers.roundaboutEnter
                  ? _turn(points: points, item: item)
                  : null,
            ),
            instruction: item.instruction,
            beginIndex: item.beginShapeIndex.clamp(0, points.length - 1),
            lengthM: (item.lengthKm * 1000).round(),
            durationS: item.timeS.round(),
          ),
      ],
      distanceM: (lengthKm * 1000).round(),
      durationS: timeS.round(),
    );
  }

  static double? _turn({
    required List<GeoPoint> points,
    required ValhallaManeuverModel item,
  }) {
    final begin = item.beginShapeIndex;
    final end = item.endShapeIndex;
    if (begin < 1 || end < 0 || end + 1 >= points.length || end < begin) {
      return null;
    }
    return RouteGeometry.turnDegrees(
      before: RouteGeometry.bearing(from: points[begin - 1], to: points[begin]),
      after: RouteGeometry.bearing(from: points[end], to: points[end + 1]),
    );
  }
}
