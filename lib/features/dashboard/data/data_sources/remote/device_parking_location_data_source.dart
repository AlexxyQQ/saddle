import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/error/app_exception.dart';
import 'parking_location_data_source.dart';

@LazySingleton(as: IParkingLocationDataSource)
class DeviceParkingLocationDataSource implements IParkingLocationDataSource {
  const DeviceParkingLocationDataSource();

  @override
  Future<({double latitude, double longitude})> currentPosition() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const PermissionException();
      }
      final access = await Geolocator.checkPermission();
      if (access != LocationPermission.whileInUse &&
          access != LocationPermission.always) {
        throw const PermissionException();
      }
      final position = await Geolocator.getCurrentPosition();
      return (latitude: position.latitude, longitude: position.longitude);
    } on LocationServiceDisabledException catch (error) {
      throw PermissionException(cause: error);
    } on PermissionDeniedException catch (error) {
      throw PermissionException(cause: error);
    }
  }

  @override
  Future<String?> place({
    required double latitude,
    required double longitude,
  }) async {
    final mark = (await placemarkFromCoordinates(
      latitude,
      longitude,
    )).firstOrNull;
    if (mark == null) {
      return null;
    }
    final area = [mark.subLocality, mark.locality]
        .whereType<String>()
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .firstOrNull;
    final parts = [
      area,
      mark.thoroughfare?.trim(),
    ].whereType<String>().where((s) => s.isNotEmpty).toSet();
    return parts.isEmpty ? null : parts.join(', ');
  }
}
