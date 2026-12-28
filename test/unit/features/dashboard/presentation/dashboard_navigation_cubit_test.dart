import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/vehicle/domain/entities/nav_step.dart';
import 'package:saddle/core/services/vehicle/domain/enums/maneuver.dart';
import 'package:saddle/features/dashboard/presentation/bloc/dashboard_navigation_cubit.dart';
import 'package:saddle/features/dashboard/presentation/enums/dashboard_navigation_status.dart';
import 'package:saddle/features/dashboard/presentation/enums/maneuver_content.dart';
import 'package:saddle/features/ride_assist/domain/usecases/watch_navigation_use_case.dart';

import '../../../../widget/helpers/test_app.dart';

class _Watch extends Mock implements WatchNavigationUseCase {}

void main() {
  setUpAll(loadTestTranslations);
  const step = NavStep(
    distanceToTurnM: 300,
    etaSeconds: 3900,
    distanceLeftM: 4500,
    maneuver: Maneuver.sharpLeft,
    instruction: 'MG Road',
  );
  const failure = Failure(
    messageKey: 'error.key',
    type: FailureType.permission,
  );
  late _Watch watch;
  late StreamController<NavStep?> steps;

  setUp(() {
    watch = _Watch();
    steps = StreamController.broadcast();
    when(() => watch()).thenAnswer((_) => steps.stream);
  });
  tearDown(() => steps.close());

  DashboardNavigationCubit build() =>
      DashboardNavigationCubit(watchNavigation: watch);

  blocTest<DashboardNavigationCubit, DashboardNavigationState>(
    'follows the route from loading to active to idle',
    build: build,
    seed: () =>
        const DashboardNavigationState(status: DashboardNavigationStatus.idle),
    act: (cubit) async {
      await cubit.watch();
      steps
        ..add(step)
        ..add(null);
    },
    expect: () => const [
      DashboardNavigationState(),
      DashboardNavigationState(
        status: DashboardNavigationStatus.active,
        step: step,
      ),
      DashboardNavigationState(status: DashboardNavigationStatus.idle),
    ],
  );

  blocTest<DashboardNavigationCubit, DashboardNavigationState>(
    'a stream error is a failure and watch retries',
    build: build,
    act: (cubit) async {
      await cubit.watch();
      steps.addError(failure);
      await pumpEventQueue();
      await cubit.watch();
      steps.add(step);
    },
    expect: () => const [
      DashboardNavigationState(),
      DashboardNavigationState(
        status: DashboardNavigationStatus.failure,
        failure: failure,
      ),
      DashboardNavigationState(),
      DashboardNavigationState(
        status: DashboardNavigationStatus.active,
        step: step,
      ),
    ],
    verify: (_) => verify(() => watch()).called(2),
  );

  blocTest<DashboardNavigationCubit, DashboardNavigationState>(
    'unknown errors read as unknown failures',
    build: build,
    act: (cubit) async {
      await cubit.watch();
      steps.addError(StateError('x'));
    },
    expect: () => const [
      DashboardNavigationState(),
      DashboardNavigationState(
        status: DashboardNavigationStatus.failure,
        failure: Failure.unknown(),
      ),
    ],
  );

  test('closing stops listening', () async {
    final cubit = build();
    await cubit.watch();
    await cubit.close();
    expect(steps.hasListener, isFalse);
  });

  test('concurrent watch calls keep only the latest subscription', () async {
    final cancelGate = Completer<void>();
    final first = StreamController<NavStep?>.broadcast(
      onCancel: () => cancelGate.future,
    );
    final second = StreamController<NavStep?>.broadcast();
    final third = StreamController<NavStep?>.broadcast();
    final streams = [first.stream, second.stream, third.stream];
    var calls = 0;
    when(() => watch()).thenAnswer((_) => streams[calls++]);
    final cubit = build();
    await cubit.watch();
    final stale = cubit.watch();
    final latest = cubit.watch();
    cancelGate.complete();
    await Future.wait([stale, latest]);
    expect(first.hasListener, isFalse);
    expect(second.hasListener, isTrue);
    expect(third.hasListener, isFalse);
    await cubit.close();
    expect(second.hasListener, isFalse);
    await first.close();
    await second.close();
    await third.close();
  });

  test('state text', () {
    const active = DashboardNavigationState(
      status: DashboardNavigationStatus.active,
      step: step,
    );
    expect(active.title, 'Sharp left');
    expect(active.icon, Icons.turn_sharp_left);
    expect(active.distance, '300 m');
    expect(active.detail, 'MG Road · 1 h 5 min · 4.5 km left');
    expect(
      active.copyWith(step: step.copyWith(instruction: ' ')).detail,
      '1 h 5 min · 4.5 km left',
    );
    expect(DashboardNavigationState.meters(value: 1200), '1.2 km');
    expect(const DashboardNavigationState().detail, isNotEmpty);
    expect(const DashboardNavigationState().distance, isNotEmpty);
    expect(
      const DashboardNavigationState(
        status: DashboardNavigationStatus.failure,
        failure: Failure.unknown(),
      ).detail,
      isNotEmpty,
    );
  });

  test('status rules', () {
    expect(DashboardNavigationStatus.loading.isLoading, isTrue);
    expect(DashboardNavigationStatus.idle.isVisible, isFalse);
    expect(DashboardNavigationStatus.active.isVisible, isTrue);
    expect(DashboardNavigationStatus.failure.canRetry, isTrue);
    expect(DashboardNavigationStatus.active.canRetry, isFalse);
  });

  test('every maneuver has an icon and a title in both languages', () {
    for (final file in ['en-GB', 'ne-NP']) {
      final json =
          jsonDecode(File('assets/translations/$file.json').readAsStringSync())
              as Map<String, dynamic>;
      final maneuvers =
          ((json['features'] as Map)['dashboard'] as Map)['navigation'] as Map;
      for (final maneuver in Maneuver.values) {
        expect(
          (maneuvers['maneuvers'] as Map)[maneuver.name],
          isA<String>(),
          reason: '$file ${maneuver.name}',
        );
        expect(maneuver.icon, isA<IconData>());
      }
    }
  });
}
