import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/router/app_router.dart';
import 'package:saddle/config/constants/paths/app_path.dart';
import 'package:saddle/core/generic/presentation/bloc/paged_list_bloc.dart';
import 'package:saddle/core/services/navigation/presentation/navigation_service.dart';
import 'package:saddle/core/services/notification/domain/notification_launch.dart';
import 'package:saddle/features/analytics/domain/params/ride_filter.dart';
import 'package:saddle/features/analytics/presentation/bloc/ride_actions_bloc.dart';
import 'package:saddle/features/analytics/presentation/bloc/ride_history_bloc.dart';
import 'package:saddle/features/app_settings/domain/entities/app_preferences.dart';
import 'package:saddle/features/app_settings/domain/usecases/get_app_preferences_use_case.dart';
import 'package:saddle/features/care/presentation/bloc/care_bloc.dart';
import 'package:saddle/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:saddle/features/dashboard/presentation/bloc/dashboard_navigation_cubit.dart';
import 'package:saddle/features/dashboard/presentation/bloc/dashboard_weather_cubit.dart';
import 'package:saddle/features/permission/presentation/bloc/permission_bloc.dart';
import 'package:saddle/features/splash/presentation/views/screens/splash_screen.dart';

import '../../helpers/mock_dashboard_bloc.dart';
import '../../helpers/mock_dashboard_navigation_cubit.dart';
import '../../helpers/mock_dashboard_weather_cubit.dart';
import '../../helpers/mock_permission_bloc.dart';
import '../../helpers/test_app.dart';

class MockGetAppPreferences extends Mock implements GetAppPreferencesUseCase {}

class _FakeNotificationLaunch implements INotificationLaunch {
  int opened = 0;

  @override
  Future<void> openPendingLaunchDestination() async => opened++;
}

class _MockRideHistoryBloc extends MockBloc<PagedListEvent, RideHistoryState>
    implements RideHistoryBloc {}

class _MockRideActionsBloc extends MockBloc<RideActionsEvent, RideActionsState>
    implements RideActionsBloc {}

class _MockCareBloc extends MockBloc<CareEvent, CareState>
    implements CareBloc {}

void main() {
  setUpAll(loadTestTranslations);

  Future<AppRouter> launch({
    required WidgetTester tester,
    required bool hasOnboarded,
    String? coldPath,
    INotificationLaunch? launcher,
  }) async {
    final preferences = MockGetAppPreferences();
    when(
      preferences.call,
    ).thenReturn(AppPreferences(hasOnboarded: hasOnboarded));
    final locator = GetIt.asNewInstance()
      ..registerSingleton<GetAppPreferencesUseCase>(preferences);
    if (launcher != null) {
      locator.registerSingleton<INotificationLaunch>(launcher);
    }
    final bloc = MockDashboardBloc();
    whenListen(
      bloc,
      const Stream<DashboardState>.empty(),
      initialState: const DashboardState(),
    );
    locator.registerFactory<DashboardBloc>(() => bloc);
    final weather = MockDashboardWeatherCubit();
    whenListen(
      weather,
      const Stream<DashboardWeatherState>.empty(),
      initialState: const DashboardWeatherState(),
    );
    when(weather.load).thenAnswer((_) async {});
    locator.registerFactory<DashboardWeatherCubit>(() => weather);
    final navigation = MockDashboardNavigationCubit();
    whenListen(
      navigation,
      const Stream<DashboardNavigationState>.empty(),
      initialState: const DashboardNavigationState(),
    );
    when(navigation.watch).thenAnswer((_) async {});
    locator.registerFactory<DashboardNavigationCubit>(() => navigation);
    final permissions = MockPermissionBloc();
    whenListen(
      permissions,
      const Stream<PermissionState>.empty(),
      initialState: const PermissionState(),
    );
    locator.registerFactory<PermissionBloc>(() => permissions);
    final history = _MockRideHistoryBloc();
    whenListen(
      history,
      const Stream<RideHistoryState>.empty(),
      initialState: const RideHistoryState(query: RideFilter()),
    );
    locator.registerFactory<RideHistoryBloc>(() => history);
    final actions = _MockRideActionsBloc();
    whenListen(
      actions,
      const Stream<RideActionsState>.empty(),
      initialState: const RideActionsState(),
    );
    locator.registerFactory<RideActionsBloc>(() => actions);
    final care = _MockCareBloc();
    whenListen(
      care,
      const Stream<CareState>.empty(),
      initialState: const CareState(),
    );
    locator.registerFactory<CareBloc>(() => care);
    final router = AppRouter();
    if (coldPath != null) {
      await NavigationService(router: router).navigateToPath(path: coldPath);
    }
    await tester.pumpWidget(routerApp(router.config(), locator: locator));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return router;
  }

  testWidgets('a first run opens onboarding at the launch step', (
    tester,
  ) async {
    final router = await launch(tester: tester, hasOnboarded: false);
    expect(router.stack.map((page) => page.name), [OnboardingRoute.name]);
    expect(router.topMatch.name, OnboardingLaunchRoute.name);
  });

  testWidgets('an onboarded rider goes straight to the dashboard', (
    tester,
  ) async {
    final router = await launch(tester: tester, hasOnboarded: true);
    expect(router.stack.map((page) => page.name), [DashboardRoute.name]);
  });

  testWidgets('a cold notification destination opens on the first frame', (
    tester,
  ) async {
    final router = await launch(
      tester: tester,
      hasOnboarded: true,
      coldPath: AppPaths.dashboard,
    );
    expect(find.byType(SplashScreen), findsNothing);
    expect(router.stack.map((page) => page.name), [DashboardRoute.name]);
    expect(router.canPop(), isFalse);
  });

  testWidgets('a pending launch destination is opened once onboarded', (
    tester,
  ) async {
    final launcher = _FakeNotificationLaunch();
    await launch(tester: tester, hasOnboarded: true, launcher: launcher);
    expect(launcher.opened, 1);
  });

  testWidgets('a pending launch destination never bypasses onboarding', (
    tester,
  ) async {
    final launcher = _FakeNotificationLaunch();
    final router = await launch(
      tester: tester,
      hasOnboarded: false,
      launcher: launcher,
    );
    expect(launcher.opened, 0);
    expect(router.stack.map((page) => page.name), [OnboardingRoute.name]);
  });
}
