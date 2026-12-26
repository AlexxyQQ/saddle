import '../entities/crash_position.dart';

abstract final class CrashMapLink {
  static String google({required CrashPosition position}) =>
      'https://maps.google.com/?q=${_coord(position.latitude)},'
      '${_coord(position.longitude)}';

  static String openStreetMap({required CrashPosition position}) =>
      'https://www.openstreetmap.org/?mlat=${_coord(position.latitude)}'
      '&mlon=${_coord(position.longitude)}'
      '#map=17/${_coord(position.latitude)}/${_coord(position.longitude)}';

  static String both({required CrashPosition position}) =>
      '${google(position: position)}\n${openStreetMap(position: position)}';

  static String _coord(double value) => value.toStringAsFixed(5);
}
