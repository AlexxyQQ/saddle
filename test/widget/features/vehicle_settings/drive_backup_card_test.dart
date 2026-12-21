import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/features/vehicle_settings/domain/entities/drive_backup_status.dart';
import 'package:saddle/features/vehicle_settings/presentation/bloc/drive_backup_cubit.dart';
import 'package:saddle/features/vehicle_settings/presentation/bloc/drive_backup_state.dart';
import 'package:saddle/features/vehicle_settings/presentation/views/widgets/drive_backup_card.dart';

import '../../helpers/test_app.dart';

class _Cubit extends MockCubit<DriveBackupState> implements DriveBackupCubit {}

void main() {
  setUpAll(loadTestTranslations);

  const connected = DriveBackupStatus(
    available: true,
    email: 'rider@example.com',
  );

  late _Cubit cubit;

  setUp(() {
    cubit = _Cubit();
    when(() => cubit.restore()).thenAnswer((_) async {});
  });

  Future<void> pump(WidgetTester tester, DriveBackupStatus status) {
    whenListen(
      cubit,
      const Stream<DriveBackupState>.empty(),
      initialState: DriveBackupState(status: status),
    );
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: BlocProvider<DriveBackupCubit>.value(
              value: cubit,
              child: const DriveBackupCard(),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('offers only connect before an account is linked', (
    tester,
  ) async {
    await pump(tester, const DriveBackupStatus(available: true));

    expect(find.byKey(const Key('drive_backup_connect')), findsOneWidget);
    expect(find.byKey(const Key('drive_backup_upload')), findsNothing);
  });

  testWidgets('explains that this build cannot use Drive', (tester) async {
    await pump(tester, const DriveBackupStatus());

    expect(find.byKey(const Key('drive_backup_connect')), findsNothing);
    expect(
      find.text('Google Drive backup is unavailable in this build.'),
      findsOneWidget,
    );
  });

  testWidgets('restores only after confirming the replacement', (tester) async {
    await pump(tester, connected);
    expect(find.text('Account: rider@example.com'), findsOneWidget);
    expect(find.text('No backup yet'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('drive_backup_restore')));
    await tester.tap(find.byKey(const Key('drive_backup_restore')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('drive_backup_restore_confirm_cancel')),
    );
    await tester.pumpAndSettle();
    verifyNever(() => cubit.restore());

    await tester.tap(find.byKey(const Key('drive_backup_restore')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('drive_backup_restore_confirm')));
    await tester.pumpAndSettle();

    verify(() => cubit.restore()).called(1);
  });
}
