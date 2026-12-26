import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/services/vehicle/domain/entities/nav_step.dart';
import 'package:saddle/core/services/vehicle/domain/enums/maneuver.dart';
import 'package:saddle/features/ride_assist/domain/enums/caller_sharing_status.dart';
import 'package:saddle/features/ride_assist/domain/services/call_session.dart';
import 'package:saddle/features/ride_assist/domain/services/caller_sharing.dart';
import 'package:saddle/features/ride_assist/domain/services/message_session.dart';
import 'package:saddle/features/ride_assist/domain/services/navigation_session.dart';
import 'package:saddle/features/ride_assist/domain/usecases/set_caller_sharing_use_case.dart';
import 'package:saddle/features/ride_assist/domain/usecases/start_ride_assist_use_case.dart';
import 'package:saddle/features/ride_assist/domain/usecases/watch_caller_sharing_use_case.dart';
import 'package:saddle/features/ride_assist/domain/usecases/watch_navigation_use_case.dart';

class _MockNavigation extends Mock implements INavigationSession {}

class _MockCalls extends Mock implements ICallSession {}

class _MockSharing extends Mock implements ICallerSharing {}

class _MockMessages extends Mock implements IMessageSession {}

void main() {
  test('start runs every session', () {
    final navigation = _MockNavigation();
    final calls = _MockCalls();
    final sharing = _MockSharing();
    final messages = _MockMessages();
    StartRideAssistUseCase(
      navigation: navigation,
      calls: calls,
      sharing: sharing,
      messages: messages,
    )();
    verify(navigation.start).called(1);
    verify(calls.start).called(1);
    verify(sharing.start).called(1);
    verify(messages.start).called(1);
  });

  test('caller sharing is watched and set through the service', () async {
    final sharing = _MockSharing();
    when(
      sharing.watch,
    ).thenAnswer((_) => Stream.value(CallerSharingStatus.waiting));
    when(
      () => sharing.setEnabled(enabled: true),
    ).thenAnswer((_) async => const Right(null));
    expect(await WatchCallerSharingUseCase(sharing: sharing)().toList(), [
      CallerSharingStatus.waiting,
    ]);
    await SetCallerSharingUseCase(sharing: sharing)(enabled: true);
    verify(() => sharing.setEnabled(enabled: true)).called(1);
  });

  test('watch streams the session steps', () async {
    const step = NavStep(
      distanceToTurnM: 100,
      etaSeconds: 60,
      distanceLeftM: 1000,
      maneuver: Maneuver.left,
      instruction: 'Main St',
    );
    final navigation = _MockNavigation();
    when(navigation.watch).thenAnswer((_) => Stream.fromIterable([step, null]));
    expect(await WatchNavigationUseCase(session: navigation)().toList(), [
      step,
      null,
    ]);
  });
}
