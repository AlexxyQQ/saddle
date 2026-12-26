import '../models/place_model.dart';

abstract final class PhotonParser {
  static List<PlaceModel> places(Map<String, dynamic> json) {
    final features = json['features'];
    if (features is! List<dynamic>) {
      return const [];
    }
    return [
      for (final feature in features)
        if (feature is Map<String, dynamic>) ?_place(feature: feature),
    ];
  }

  static PlaceModel? _place({required Map<String, dynamic> feature}) {
    final geometry = feature['geometry'];
    final properties = feature['properties'];
    if (geometry is! Map<String, dynamic> ||
        properties is! Map<String, dynamic>) {
      return null;
    }
    final coordinates = geometry['coordinates'];
    if (coordinates is! List<dynamic> ||
        coordinates.length < 2 ||
        coordinates[0] is! num ||
        coordinates[1] is! num) {
      return null;
    }
    final name = _text(properties['name']) ?? _street(properties);
    if (name == null) {
      return null;
    }
    final seen = <String>{name};
    final detail = [
      _street(properties),
      _text(properties['district']),
      _text(properties['city']),
      _text(properties['state']),
      _text(properties['country']),
    ].whereType<String>().where(seen.add).join(', ');
    return PlaceModel(
      name: name,
      detail: detail,
      latitude: (coordinates[1] as num).toDouble(),
      longitude: (coordinates[0] as num).toDouble(),
    );
  }

  static String? _street(Map<String, dynamic> properties) {
    final street = _text(properties['street']);
    if (street == null) {
      return null;
    }
    final number = _text(properties['housenumber']);
    return number == null ? street : '$street $number';
  }

  static String? _text(Object? value) {
    if (value is! String) {
      return null;
    }
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
