import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../config/constants/locales/app_locales.dart';
import '../config/env/app_env.dart';
import '../core/error/guard_error_hook.dart';
import '../core/services/analytics/domain/analytics_service.dart';
import '../core/services/analytics/presentation/analytics_lifecycle_observer.dart';
import '../core/services/logger/data/app_logger.dart';
import '../core/services/logger/data/logger_service.dart';

import '../core/services/notification/data/notification_service.dart';

import '../core/services/vehicle/domain/garage_display_sync.dart';
import '../core/services/vehicle/domain/garage_store.dart';
import '../core/session/session.dart';
import '../features/analytics/domain/usecases/start_missed_ride_detector_use_case.dart';
import '../features/analytics/domain/usecases/start_ride_recorder_use_case.dart';
import '../features/app_settings/domain/usecases/get_app_preferences_use_case.dart';
import '../features/care/domain/usecases/start_care_monitor_use_case.dart';
import '../features/care/presentation/notifiers/care_alert_notifier.dart';
import '../features/crash_alert/presentation/notifiers/crash_alert_notifier.dart';
import '../features/ride_assist/domain/usecases/start_ride_assist_use_case.dart';
import '../features/vehicle_search/domain/usecases/start_vehicle_search_use_case.dart';
import '../features/vehicle_search/presentation/notifiers/vehicle_search_notifier.dart';
import '../features/vehicle_settings/domain/usecases/get_drive_connection_use_case.dart';
import '../features/vehicle_settings/domain/usecases/get_local_backup_status_use_case.dart';
import '../features/vehicle_settings/domain/usecases/start_drive_auto_backup_use_case.dart';
import '../features/vehicle_settings/domain/usecases/start_local_auto_backup_use_case.dart';
import '../features/weather/domain/usecases/start_weather_display_sync_use_case.dart';
import 'di/service_locator.dart';
import 'error/app_error_reporter.dart';
import 'error/startup_error_app.dart';
import 'observers/app_bloc_observer.dart';

abstract final class Bootstrap {
  static const Duration _analyticsInitTimeout = Duration(seconds: 3);
  static const Duration _notificationInitTimeout = Duration(seconds: 5);
  static const Duration _garageLoadTimeout = Duration(seconds: 5);

  static Future<void> _bounded(
    String what,
    Future<void> Function() body,
    Duration timeout,
  ) async {
    try {
      await body().timeout(timeout);
    } catch (error, stackTrace) {
      AppLogger.error(
        '$what failed or timed out',
        error: error,
        stackTrace: stackTrace,
        name: 'Bootstrap',
      );
    }
  }

  static void _start(String what, Object? Function() body) {
    try {
      final result = body();
      if (result is Future<Object?>) {
        unawaited(
          result.catchError((Object error, StackTrace stackTrace) {
            _logStartFailure(what, error, stackTrace);
            return null;
          }),
        );
      }
    } catch (error, stackTrace) {
      _logStartFailure(what, error, stackTrace);
    }
  }

  static void _logStartFailure(String what, Object error, StackTrace stack) =>
      AppLogger.error(
        '$what failed to start',
        error: error,
        stackTrace: stack,
        name: 'Bootstrap',
      );

  static Future<void> run({
    required FutureOr<Widget> Function(GetIt locator) builder,
    Future<void> Function()? initializers,
    ILoggerService? logger,
  }) async {
    final locator = GetIt.asNewInstance();
    final appLogger = logger ?? LoggerService.platformDefault();
    final errors = AppErrorReporter(
      logger: appLogger,
      analytics: () => locator.isRegistered<IAnalyticsService>()
          ? locator<IAnalyticsService>()
          : null,
    );
    await runZonedGuarded(
      () async {
        WidgetsFlutterBinding.ensureInitialized();
        errors.install();
        Bloc.observer = const AppBlocObserver();
        try {
          AppEnv.validate();

          await EasyLocalization.ensureInitialized();

          await initializers?.call();

          await configureInjection(locator: locator);
          final session = locator<ISessionManager>();
          await session.restore();

          final analytics = locator<IAnalyticsService>();
          await _bounded(
            'Analytics initialization',
            analytics.initialize,
            _analyticsInitTimeout,
          );
          locator<AnalyticsLifecycleObserver>().install();
          session.registerLogoutHook(hook: analytics.clearIdentity);
          if (session.status == SessionStatus.unauthenticated) {
            await _bounded(
              'Analytics identity reset',
              analytics.clearIdentity,
              _analyticsInitTimeout,
            );
          }
          await _bounded(
            'NotificationService initialization',
            () => locator<NotificationService>().initialize(),
            _notificationInitTimeout,
          );
          await _bounded(
            'Garage load',
            () => locator<IGarageStore>().load(),
            _garageLoadTimeout,
          );

          _start(
            'StartWeatherDisplaySync',
            () => locator<StartWeatherDisplaySyncUseCase>()(),
          );
          _start('StartRideAssist', () => locator<StartRideAssistUseCase>()());
          _start(
            'GarageDisplaySync',
            () => locator<IGarageDisplaySync>().start(),
          );
          _start(
            'StartCareMonitor',
            () => locator<StartCareMonitorUseCase>()(),
          );
          _start(
            'StartDriveAutoBackup',
            () => locator<StartDriveAutoBackupUseCase>()(),
          );
          _start(
            'GetDriveConnection',
            () => locator<GetDriveConnectionUseCase>()(),
          );
          _start(
            'StartLocalAutoBackup',
            () => locator<StartLocalAutoBackupUseCase>()(),
          );
          _start(
            'GetLocalBackupStatus',
            () => locator<GetLocalBackupStatusUseCase>()(),
          );
          _start(
            'StartRideRecorder',
            () => locator<StartRideRecorderUseCase>()(),
          );
          _start(
            'StartMissedRideDetector',
            () => locator<StartMissedRideDetectorUseCase>()(),
          );
          _start(
            'CareAlertNotifier',
            () => locator<CareAlertNotifier>().start(),
          );
          _start(
            'VehicleSearchNotifier',
            () => locator<VehicleSearchNotifier>().start(),
          );
          _start(
            'StartVehicleSearch',
            () => locator<StartVehicleSearchUseCase>()(),
          );
          _start(
            'CrashAlertNotifier',
            () => locator<CrashAlertNotifier>().start(),
          );

          final startLocale = AppLocales.resolveStart(
            savedTag: locator<GetAppPreferencesUseCase>()().localeTag,
            deviceLocale: PlatformDispatcher.instance.locale,
          );

          runApp(
            EasyLocalization(
              supportedLocales: AppLocales.appLocales,
              // ignore: avoid_hardcoded_strings_in_widgets
              path: 'assets/translations',
              fallbackLocale: AppLocales.fallback,
              startLocale: startLocale,
              saveLocale: false,
              useFallbackTranslations: true,
              child: RepositoryProvider<GetIt>.value(
                value: locator,
                child: await builder(locator),
              ),
            ),
          );
        } catch (error, stackTrace) {
          errors.onZoneError(error, stackTrace, fatal: true);
          runApp(const StartupErrorApp());
        }
      },
      errors.onZoneError,
      zoneValues: {AppLogger: appLogger, GuardErrorHook: errors.onGuardError},
    );
  }
}
