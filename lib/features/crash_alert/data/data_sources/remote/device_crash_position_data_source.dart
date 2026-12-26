import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:injectable/injectable.dart';

import '../../../domain/entities/crash_position.dart';
import 'crash_position_data_source.dart';

@LazySingleton(as: ICrashPositionDataSource)
class DeviceCrashPositionDataSource implements ICrashPositionDataSource {
  const DeviceCrashPositionDataSource();

  static const double msToKmh = 3.6;

  @override
  Stream<CrashPosition> fixes() async* {
    if (!await _allowed()) {
      return;
    }
    yield* Geolocator.getPositionStream(
      locationSettings: _settings(),
    ).map(_toPosition);
  }

  LocationSettings _settings() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.high,
        activityType: ActivityType.automotiveNavigation,
      );
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.high,
        intervalDuration: const Duration(seconds: 1),
      );
    }
    return const LocationSettings(accuracy: LocationAccuracy.high);
  }

  @override
  Future<CrashPosition?> lastKnown() async {
    if (!await _allowed()) {
      return null;
    }
    final position = await Geolocator.getLastKnownPosition();
    return position == null ? null : _toPosition(position);
  }

  Future<bool> _allowed() async {
    final access = await Geolocator.checkPermission();
    return (access == LocationPermission.whileInUse ||
            access == LocationPermission.always) &&
        await Geolocator.isLocationServiceEnabled();
  }

  static CrashPosition _toPosition(Position position) => CrashPosition(
    latitude: position.latitude,
    longitude: position.longitude,
    atMs: DateTime.now().millisecondsSinceEpoch,
    speedKmh: position.speed < 0 ? null : position.speed * msToKmh,
  );
}
