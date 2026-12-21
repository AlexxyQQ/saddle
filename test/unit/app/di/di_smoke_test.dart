import 'package:auto_route/auto_route.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:saddle/app/di/service_locator.dart';
import 'package:saddle/core/network/api_client.dart';
import 'package:saddle/core/services/analytics/domain/analytics_service.dart';
import 'package:saddle/core/session/session.dart';
import 'package:saddle/core/storage/database/app_database.dart';
import 'package:saddle/core/storage/encrypted_hive_store.dart';
import 'package:saddle/core/storage/key_value_stores.dart';
import 'package:saddle/features/app_settings/presentation/bloc/locale_cubit.dart';
import 'package:saddle/features/permission/domain/repositories/permission_repository.dart';
import 'package:saddle/features/permission/presentation/bloc/permission_bloc.dart';
import 'package:saddle/features/permission/presentation/routes/permission_gate.dart';
import 'package:saddle/features/vehicle_settings/domain/repositories/drive_backup_repository.dart';
import 'package:saddle/features/vehicle_settings/presentation/bloc/drive_backup_cubit.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  final locator = GetIt.asNewInstance();

  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await configureInjection(locator: locator);
  });

  tearDownAll(() => locator.reset());

  test('core infrastructure resolves', () {
    expect(locator<IApiClient>(), isNotNull);
    expect(locator<ISecureStore>(), isNotNull);
    expect(locator<IPreferencesStore>(), isNotNull);
    expect(locator<EncryptedHiveStore>(), isNotNull);
    expect(locator<IAnalyticsService>(), isNotNull);
    expect(locator<ITokenStore>(), isNotNull);
    expect(locator<ISessionManager>(), isNotNull);
  });

  test('features resolve through their interfaces', () {});

  test('permission module resolves', () {
    expect(locator<IPermissionRepository>(), isNotNull);
    expect(locator<PermissionGate>(), isNotNull);
    expect(locator<PermissionBloc>(), isNotNull);
  });

  test('presentation roots resolve', () {
    expect(locator<RootStackRouter>(), isNotNull);
    final locale = locator<LocaleCubit>(param1: const Locale('en', 'GB'));
    addTearDown(locale.close);
    expect(locale.state.currentLocale, const Locale('en', 'GB'));
  });

  test('Drive backup resolves without signing in', () async {
    await locator.unregister<AppDatabase>();
    locator.registerSingleton(
      AppDatabase(executor: NativeDatabase.memory()),
      dispose: (database) => database.close(),
    );
    expect(locator<IDriveBackupRepository>().status.email, isNull);
    final cubit = locator<DriveBackupCubit>();
    addTearDown(cubit.close);
    expect(cubit.state.status.email, isNull);
  });
}
