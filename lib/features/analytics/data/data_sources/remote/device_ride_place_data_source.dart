import 'dart:async';

import 'package:easy_localization/easy_localization.dart'
    show StringTranslateExtension;
import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:injectable/injectable.dart';
import 'package:rxdart/rxdart.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/error/app_exception.dart';
import '../../../../../core/services/lifecycle/domain/app_lifecycle.dart';
import '../../../../../core/services/lifecycle/domain/enums/app_lifecycle_status.dart';
import '../../../../../core/services/logger/data/app_logger.dart';
import '../../../domain/entities/geo_fix.dart';
import '../../enums/location_signal.dart';
import 'ride_place_data_source.dart';

@LazySingleton(as: IRidePlaceDataSource)
class DeviceRidePlaceDataSource implements IRidePlaceDataSource {
  DeviceRidePlaceDataSource({required IAppLifecycle lifecycle})
    : _lifecycle = lifecycle;

  static const Duration interval = Duration(seconds: 1);
  static const Duration currentFixTimeout = Duration(seconds: 15);

  final IAppLifecycle _lifecycle;
  bool _openedVisible = false;

  bool get _visible => _lifecycle.current == AppLifecycleStatus.resumed;

  @override
  Stream<GeoFix> watchFixes() async* {
    _openedVisible = false;
    if (!await _permitted()) {
      throw const PermissionException(debugMessage: 'location permission');
    }
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const PermissionException(debugMessage: 'location services off');
    }
    final visible = _visible;
    _openedVisible = visible;
    yield* Geolocator.getPositionStream(
      locationSettings: _routeSettings(visible: visible),
    ).map(
      (position) => GeoFix(
        t: position.timestamp.millisecondsSinceEpoch,
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyM: position.accuracy,
        speedMps: position.speed >= 0 ? position.speed : null,
      ),
    );
  }

  @override
  Stream<LocationSignal> watchSignals() => Rx.merge([
    _lifecycle.changes
        .where((state) => state == AppLifecycleStatus.resumed)
        .map(
          (_) => _openedVisible ? LocationSignal.retry : LocationSignal.upgrade,
        ),
    Geolocator.getServiceStatusStream()
        .where((status) => status == ServiceStatus.enabled)
        .map((_) => LocationSignal.retry),
  ]);

  @override
  bool canReopenFixes() => !_openedVisible || _visible;

  @override
  Future<GeoFix?> currentFix() async {
    if (!await _permitted() || !await Geolocator.isLocationServiceEnabled()) {
      return null;
    }
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: currentFixTimeout,
        ),
      );
      return GeoFix(
        t: position.timestamp.millisecondsSinceEpoch,
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyM: position.accuracy,
        speedMps: position.speed >= 0 ? position.speed : null,
      );
    } on TimeoutException {
      return null;
    }
  }

  Future<bool> _permitted() async {
    final access = await Geolocator.checkPermission();
    return access == LocationPermission.whileInUse ||
        access == LocationPermission.always;
  }

  LocationSettings _routeSettings({required bool visible}) {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        activityType: ActivityType.automotiveNavigation,
        showBackgroundLocationIndicator: true,
      );
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        intervalDuration: interval,
        foregroundNotificationConfig: visible
            ? ForegroundNotificationConfig(
                notificationTitle: LocaleKeys
                    .features_analytics_trackingNotice_title
                    .tr(),
                notificationText: LocaleKeys
                    .features_analytics_trackingNotice_body
                    .tr(),
              )
            : null,
      );
    }
    return const LocationSettings(accuracy: LocationAccuracy.bestForNavigation);
  }

  @override
  Future<String?> placeHere() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return null;
      }
      if (!await _permitted()) {
        return null;
      }
      final position = await Geolocator.getCurrentPosition();
      final mark = (await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      )).firstOrNull;
      if (mark == null) {
        return null;
      }
      return [mark.subLocality, mark.locality]
          .whereType<String>()
          .map((part) => part.trim())
          .where((part) => part.isNotEmpty)
          .firstOrNull;
    } on PermissionDeniedException catch (error) {
      throw PermissionException(cause: error);
    } on LocationServiceDisabledException catch (error) {
      throw PermissionException(cause: error);
    } on Object catch (error, stackTrace) {
      AppLogger.warning(
        'Place lookup failed',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }
}
