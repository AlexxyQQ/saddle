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
import 'observers/app_bloc_observer.dart';

abstract final class Bootstrap {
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
        AppEnv.validate();

        await EasyLocalization.ensureInitialized();

        await initializers?.call();

        await configureInjection(locator: locator);
        final session = locator<ISessionManager>();
        await session.restore();

        final analytics = locator<IAnalyticsService>();
        await analytics.initialize();
        locator<AnalyticsLifecycleObserver>().install();
        session.registerLogoutHook(hook: analytics.clearIdentity);
        if (session.status == SessionStatus.unauthenticated) {
          await analytics.clearIdentity();
        }

        try {
          await locator<NotificationService>().initialize();
        } catch (error, stackTrace) {
          AppLogger.error(
            'NotificationService initialization failed',
            error: error,
            stackTrace: stackTrace,
            name: 'Bootstrap',
          );
        }

        try {
          await locator<IGarageStore>().load();
        } catch (error, stackTrace) {
          AppLogger.error(
            'Garage load failed',
            error: error,
            stackTrace: stackTrace,
            name: 'Bootstrap',
          );
        }

        locator<StartWeatherDisplaySyncUseCase>()();
        locator<StartRideAssistUseCase>()();
        locator<IGarageDisplaySync>().start();
        locator<StartCareMonitorUseCase>()();
        locator<StartDriveAutoBackupUseCase>()();
        unawaited(locator<GetDriveConnectionUseCase>()());
        locator<StartLocalAutoBackupUseCase>()();
        unawaited(locator<GetLocalBackupStatusUseCase>()());
        locator<StartRideRecorderUseCase>()();
        locator<StartMissedRideDetectorUseCase>()();
        locator<CareAlertNotifier>().start();
        locator<VehicleSearchNotifier>().start();
        locator<StartVehicleSearchUseCase>()();
        locator<CrashAlertNotifier>().start();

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
      },
      errors.onZoneError,
      zoneValues: {AppLogger: appLogger, GuardErrorHook: errors.onGuardError},
    );
  }
}
