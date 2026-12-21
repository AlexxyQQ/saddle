import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/composition/listener_access_card.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/features/permission/domain/enums/app_permission.dart';
import 'package:saddle/features/permission/domain/enums/app_permission_status.dart';
import 'package:saddle/features/permission/presentation/bloc/permission_bloc.dart';

import '../../helpers/mock_permission_bloc.dart';
import '../../helpers/test_app.dart';

void main() {
  setUpAll(loadTestTranslations);

  MockPermissionBloc permissionBloc(PermissionState state) {
    final bloc = MockPermissionBloc();
    whenListen(
      bloc,
      const Stream<PermissionState>.empty(),
      initialState: state,
    );
    return bloc;
  }

  Widget card(PermissionBloc bloc) => MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(
      body: BlocProvider<PermissionBloc>.value(
        value: bloc,
        child: const ListenerAccessCard(),
      ),
    ),
  );

  const denied = PermissionState(
    statuses: {AppPermission.notificationListener: AppPermissionStatus.denied},
  );

  testWidgets('asks for access while the listener is off', (tester) async {
    final permissions = permissionBloc(denied);
    await tester.pumpWidget(card(permissions));
    expect(find.text('Directions and calls'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dashboard_listener_open')));
    verify(
      () => permissions.add(
        const PermissionRequested(AppPermission.notificationListener),
      ),
    ).called(1);
  });

  testWidgets('rechecks access when the app resumes', (tester) async {
    final permissions = permissionBloc(denied);
    await tester.pumpWidget(card(permissions));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    verify(
      () => permissions.add(
        const PermissionChecked(AppPermission.notificationListener),
      ),
    ).called(1);
  });

  for (final status in [
    AppPermissionStatus.granted,
    AppPermissionStatus.restricted,
  ]) {
    testWidgets('is hidden when access is $status', (tester) async {
      await tester.pumpWidget(
        card(
          permissionBloc(
            PermissionState(
              statuses: {AppPermission.notificationListener: status},
            ),
          ),
        ),
      );
      expect(find.byKey(const Key('dashboard_listener')), findsNothing);
    });
  }
}
