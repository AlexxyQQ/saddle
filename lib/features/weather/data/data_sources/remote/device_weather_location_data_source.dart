import 'dart:async';

import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/error/app_exception.dart';
import 'weather_location_data_source.dart';

@LazySingleton(as: IWeatherLocationDataSource)
class DeviceWeatherLocationDataSource implements IWeatherLocationDataSource {
  const DeviceWeatherLocationDataSource();

  static const Duration fixTimeout = Duration(seconds: 15);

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
      final position =
          await _fresh() ?? await Geolocator.getLastKnownPosition();
      if (position == null) {
        throw const PermissionException();
      }
      return (latitude: position.latitude, longitude: position.longitude);
    } on LocationServiceDisabledException catch (error) {
      throw PermissionException(cause: error);
    } on PermissionDeniedException catch (error) {
      throw PermissionException(cause: error);
    }
  }

  Future<Position?> _fresh() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: fixTimeout,
        ),
      );
    } on TimeoutException {
      return null;
    }
  }

  @override
  Future<String?> place({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final mark = (await placemarkFromCoordinates(
        latitude,
        longitude,
      )).firstOrNull;
      return [mark?.subLocality, mark?.locality, mark?.subAdministrativeArea]
          .whereType<String>()
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty)
          .firstOrNull;
    } on PlatformException catch (error) {
      throw NetworkException(cause: error);
    } on NoResultFoundException catch (error) {
      throw NotFoundException(cause: error);
    }
  }
}
