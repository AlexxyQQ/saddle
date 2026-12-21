import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/composition/caller_sharing_slot.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/ride_assist/domain/enums/caller_sharing_status.dart';
import 'package:saddle/features/ride_assist/domain/services/caller_sharing.dart';
import 'package:saddle/features/ride_assist/domain/usecases/set_caller_sharing_use_case.dart';
import 'package:saddle/features/ride_assist/domain/usecases/watch_caller_sharing_use_case.dart';
import 'package:saddle/features/ride_assist/presentation/bloc/caller_sharing_cubit.dart';

import '../../helpers/test_app.dart';

class _Sharing extends Mock implements ICallerSharing {}

void main() {
  late _Sharing sharing;
  late StreamController<CallerSharingStatus> changes;
  final tile = find.byKey(const Key('caller_sharing_switch'));

  setUpAll(loadTestTranslations);

  setUp(() {
    sharing = _Sharing();
    changes = StreamController.broadcast();
    when(sharing.watch).thenAnswer((_) => changes.stream);
    addTearDown(changes.close);
  });

  Future<void> pump(WidgetTester tester, TargetPlatform platform) async {
    final locator = GetIt.asNewInstance()
      ..registerFactory(
        () => CallerSharingCubit(
          watchCallerSharing: WatchCallerSharingUseCase(sharing: sharing),
          setCallerSharing: SetCallerSharingUseCase(sharing: sharing),
        ),
      );
    await tester.pumpWidget(
      RepositoryProvider<GetIt>.value(
        value: locator,
        child: MaterialApp(
          theme: AppTheme.light.copyWith(platform: platform),
          home: const Scaffold(
            body: SingleChildScrollView(child: CallerSharingSlot()),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('explains every step on iOS', (tester) async {
    when(
      () => sharing.setEnabled(enabled: any(named: 'enabled')),
    ).thenAnswer((_) async => const Right(null));
    await pump(tester, TargetPlatform.iOS);
    expect(find.textContaining('shares all notifications'), findsOneWidget);

    await tester.tap(tile);
    await tester.pump();
    verify(() => sharing.setEnabled(enabled: true)).called(1);

    for (final (status, text) in [
      (CallerSharingStatus.waiting, 'Connect your scooter'),
      (CallerSharingStatus.needsAccess, 'Share System Notifications'),
      (CallerSharingStatus.active, 'iOS is sharing notifications'),
    ]) {
      changes.add(status);
      await tester.pumpAndSettle();
      expect(find.textContaining(text), findsOneWidget);
    }

    await tester.tap(tile);
    await tester.pump();
    verify(() => sharing.setEnabled(enabled: false)).called(1);
  });

  testWidgets('shows why the setting was not saved', (tester) async {
    when(
      () => sharing.setEnabled(enabled: true),
    ).thenAnswer((_) async => const Left(Failure.unknown()));
    await pump(tester, TargetPlatform.iOS);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.textContaining('shares all notifications'), findsNothing);
  });

  testWidgets('is hidden on Android', (tester) async {
    await pump(tester, TargetPlatform.android);
    expect(tile, findsNothing);
  });
}
