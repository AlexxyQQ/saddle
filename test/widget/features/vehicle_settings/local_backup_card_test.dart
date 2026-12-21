import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/features/vehicle_settings/domain/entities/local_backup_status.dart';
import 'package:saddle/features/vehicle_settings/presentation/bloc/local_backup_cubit.dart';
import 'package:saddle/features/vehicle_settings/presentation/bloc/local_backup_state.dart';
import 'package:saddle/features/vehicle_settings/presentation/views/widgets/local_backup_card.dart';

import '../../helpers/test_app.dart';

class _Cubit extends MockCubit<LocalBackupState> implements LocalBackupCubit {}

void main() {
  setUpAll(loadTestTranslations);

  late _Cubit cubit;

  setUp(() {
    cubit = _Cubit();
    when(() => cubit.backup()).thenAnswer((_) async {});
    when(() => cubit.exportFile()).thenAnswer((_) async {});
    when(() => cubit.restore()).thenAnswer((_) async {});
    when(
      () => cubit.setAutoBackup(enabled: any(named: 'enabled')),
    ).thenAnswer((_) async {});
  });

  Future<void> pump(WidgetTester tester, LocalBackupStatus status) {
    whenListen(
      cubit,
      const Stream<LocalBackupState>.empty(),
      initialState: LocalBackupState(status: status),
    );
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: BlocProvider<LocalBackupCubit>.value(
              value: cubit,
              child: const LocalBackupCard(),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('hides restore button before any local backup exists', (
    tester,
  ) async {
    await pump(tester, const LocalBackupStatus());

    expect(find.byKey(const Key('local_backup_save')), findsOneWidget);
    expect(find.byKey(const Key('local_backup_export')), findsOneWidget);
    expect(find.byKey(const Key('local_backup_restore')), findsNothing);
    expect(find.text('No local backup yet'), findsOneWidget);
  });

  testWidgets('triggers save and export actions from buttons', (tester) async {
    await pump(tester, const LocalBackupStatus());

    await tester.tap(find.byKey(const Key('local_backup_save')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('local_backup_export')));
    await tester.pump();

    verify(() => cubit.backup()).called(1);
    verify(() => cubit.exportFile()).called(1);
  });

  testWidgets('restores only after confirming replacement', (tester) async {
    await pump(
      tester,
      LocalBackupStatus(lastBackupAt: DateTime(2026, 7, 1, 9), backupCount: 2),
    );

    expect(find.text('Saved copies on device: 2'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('local_backup_restore')));
    await tester.tap(find.byKey(const Key('local_backup_restore')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('local_backup_restore_confirm_cancel')),
    );
    await tester.pumpAndSettle();
    verifyNever(() => cubit.restore());

    await tester.tap(find.byKey(const Key('local_backup_restore')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('local_backup_restore_confirm')));
    await tester.pumpAndSettle();

    verify(() => cubit.restore()).called(1);
  });
}
