import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/permission/domain/enums/app_permission.dart';
import 'package:saddle/features/permission/domain/enums/app_permission_status.dart';
import 'package:saddle/features/permission/domain/repositories/permission_repository.dart';
import 'package:saddle/features/permission/domain/repositories/permission_skip_repository.dart';
import 'package:saddle/features/permission/domain/usecases/check_permission_use_case.dart';
import 'package:saddle/features/permission/domain/usecases/is_permission_skipped_use_case.dart';
import 'package:saddle/features/permission/domain/usecases/mark_permission_skipped_use_case.dart';
import 'package:saddle/features/permission/domain/usecases/open_permission_settings_use_case.dart';
import 'package:saddle/features/permission/domain/usecases/request_permission_use_case.dart';
import 'package:saddle/features/permission/presentation/bloc/permission_bloc.dart';

class _MockPermissionRepository extends Mock implements IPermissionRepository {}

class _MockSkipRepository extends Mock implements IPermissionSkipRepository {}

void main() {
  late _MockPermissionRepository permissions;
  late _MockSkipRepository skips;
  late Completer<Either<Failure, AppPermissionStatus>> slowCheck;
  late Completer<Either<Failure, AppPermissionStatus>> prompt;

  const failure = Failure.unknown();

  setUpAll(() => registerFallbackValue(AppPermission.location));

  setUp(() {
    permissions = _MockPermissionRepository();
    skips = _MockSkipRepository();
    slowCheck = Completer();
    prompt = Completer();
    when(
      () => skips.isSkipped(permission: any(named: 'permission')),
    ).thenReturn(false);
  });

  PermissionBloc build() => PermissionBloc(
    check: CheckPermissionUseCase(repository: permissions),
    request: RequestPermissionUseCase(repository: permissions),
    openSettings: OpenPermissionSettingsUseCase(repository: permissions),
    isSkipped: IsPermissionSkippedUseCase(repository: skips),
    markSkipped: MarkPermissionSkippedUseCase(repository: skips),
  );

  group('PermissionChecked', () {
    blocTest<PermissionBloc, PermissionState>(
      'stores the OS status',
      setUp: () => when(
        () => permissions.check(permission: AppPermission.location),
      ).thenAnswer((_) async => const Right(AppPermissionStatus.granted)),
      build: build,
      act: (bloc) => bloc.add(const PermissionChecked(AppPermission.location)),
      expect: () => const [
        PermissionState(
          statuses: {AppPermission.location: AppPermissionStatus.granted},
        ),
      ],
      verify: (bloc) =>
          expect(bloc.state.isGranted(AppPermission.location), isTrue),
    );

    blocTest<PermissionBloc, PermissionState>(
      'loads the persisted skipped flag without granting',
      setUp: () {
        when(
          () => skips.isSkipped(permission: AppPermission.location),
        ).thenReturn(true);
        when(
          () => permissions.check(permission: AppPermission.location),
        ).thenAnswer((_) async => const Right(AppPermissionStatus.denied));
      },
      build: build,
      act: (bloc) => bloc.add(const PermissionChecked(AppPermission.location)),
      expect: () => const [
        PermissionState(
          statuses: {AppPermission.location: AppPermissionStatus.denied},
          skipped: {AppPermission.location},
        ),
      ],
      verify: (bloc) {
        expect(bloc.state.isGranted(AppPermission.location), isFalse);
        expect(bloc.state.canProceed(AppPermission.location), isTrue);
      },
    );

    blocTest<PermissionBloc, PermissionState>(
      'emits the failure',
      setUp: () => when(
        () => permissions.check(permission: AppPermission.location),
      ).thenAnswer((_) async => const Left(failure)),
      build: build,
      act: (bloc) => bloc.add(const PermissionChecked(AppPermission.location)),
      expect: () => const [PermissionState(error: failure)],
    );

    blocTest<PermissionBloc, PermissionState>(
      'overlapping checks of different permissions do not overwrite each other',
      setUp: () {
        when(
          () => permissions.check(permission: AppPermission.location),
        ).thenAnswer((_) => slowCheck.future);
        when(
          () => permissions.check(permission: AppPermission.contacts),
        ).thenAnswer((_) async => const Right(AppPermissionStatus.denied));
      },
      build: build,
      act: (bloc) async {
        bloc
          ..add(const PermissionChecked(AppPermission.location))
          ..add(const PermissionChecked(AppPermission.contacts));
        await pumpEventQueue();
        slowCheck.complete(const Right(AppPermissionStatus.granted));
      },
      expect: () => const [
        PermissionState(
          statuses: {AppPermission.contacts: AppPermissionStatus.denied},
        ),
        PermissionState(
          statuses: {
            AppPermission.contacts: AppPermissionStatus.denied,
            AppPermission.location: AppPermissionStatus.granted,
          },
        ),
      ],
    );
  });

  test('a check never overlaps a request for the same permission', () async {
    var running = 0;
    var maxRunning = 0;
    Future<Either<Failure, AppPermissionStatus>> osCall() async {
      maxRunning = ++running > maxRunning ? running : maxRunning;
      await Future<void>.delayed(const Duration(milliseconds: 10));
      running--;
      return const Right(AppPermissionStatus.granted);
    }

    when(
      () => permissions.check(permission: AppPermission.location),
    ).thenAnswer((_) => osCall());
    when(
      () => permissions.request(permission: AppPermission.location),
    ).thenAnswer((_) => osCall());
    final bloc = build()
      ..add(const PermissionRequested(AppPermission.location))
      ..add(const PermissionChecked(AppPermission.location));

    await pumpEventQueue(times: 50);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(maxRunning, 1);
    expect(bloc.state.isGranted(AppPermission.location), isTrue);
    await bloc.close();
  });

  group('PermissionRequested', () {
    blocTest<PermissionBloc, PermissionState>(
      'marks the permission as requesting, then stores the result',
      setUp: () =>
          when(
            () => permissions.request(permission: AppPermission.contacts),
          ).thenAnswer(
            (_) async => const Right(AppPermissionStatus.permanentlyDenied),
          ),
      build: build,
      act: (bloc) =>
          bloc.add(const PermissionRequested(AppPermission.contacts)),
      expect: () => const [
        PermissionState(requesting: AppPermission.contacts),
        PermissionState(
          statuses: {
            AppPermission.contacts: AppPermissionStatus.permanentlyDenied,
          },
        ),
      ],
      verify: (bloc) => expect(
        bloc.state.statusOf(AppPermission.contacts)!.requiresSettings,
        isTrue,
      ),
    );

    blocTest<PermissionBloc, PermissionState>(
      'still reports a finished request when the status did not change',
      setUp: () =>
          when(
            () => permissions.request(permission: AppPermission.contacts),
          ).thenAnswer(
            (_) async => const Right(AppPermissionStatus.permanentlyDenied),
          ),
      build: build,
      seed: () => const PermissionState(
        statuses: {
          AppPermission.contacts: AppPermissionStatus.permanentlyDenied,
        },
      ),
      act: (bloc) =>
          bloc.add(const PermissionRequested(AppPermission.contacts)),
      expect: () => const [
        PermissionState(
          statuses: {
            AppPermission.contacts: AppPermissionStatus.permanentlyDenied,
          },
          requesting: AppPermission.contacts,
        ),
        PermissionState(
          statuses: {
            AppPermission.contacts: AppPermissionStatus.permanentlyDenied,
          },
        ),
      ],
    );

    blocTest<PermissionBloc, PermissionState>(
      'clears requesting and keeps the failure when the request fails',
      setUp: () => when(
        () => permissions.request(permission: AppPermission.location),
      ).thenAnswer((_) async => const Left(failure)),
      build: build,
      act: (bloc) =>
          bloc.add(const PermissionRequested(AppPermission.location)),
      expect: () => const [
        PermissionState(requesting: AppPermission.location),
        PermissionState(error: failure),
      ],
    );

    blocTest<PermissionBloc, PermissionState>(
      'drops a second request while one is in flight',
      setUp: () => when(
        () => permissions.request(permission: AppPermission.location),
      ).thenAnswer((_) => prompt.future),
      build: build,
      act: (bloc) async {
        bloc
          ..add(const PermissionRequested(AppPermission.location))
          ..add(const PermissionRequested(AppPermission.location));
        await pumpEventQueue();
        prompt.complete(const Right(AppPermissionStatus.granted));
      },
      expect: () => const [
        PermissionState(requesting: AppPermission.location),
        PermissionState(
          statuses: {AppPermission.location: AppPermissionStatus.granted},
        ),
      ],
      verify: (_) => verify(
        () => permissions.request(permission: AppPermission.location),
      ).called(1),
    );
  });

  group('PermissionSkipped', () {
    blocTest<PermissionBloc, PermissionState>(
      'marks skipped but does NOT report granted',
      setUp: () => when(
        () => skips.markSkipped(permission: AppPermission.location),
      ).thenAnswer((_) async => const Right(null)),
      build: build,
      seed: () => const PermissionState(
        statuses: {AppPermission.location: AppPermissionStatus.denied},
      ),
      act: (bloc) => bloc.add(const PermissionSkipped(AppPermission.location)),
      expect: () => const [
        PermissionState(
          statuses: {AppPermission.location: AppPermissionStatus.denied},
          skipped: {AppPermission.location},
        ),
      ],
      verify: (bloc) {
        expect(bloc.state.isGranted(AppPermission.location), isFalse);
        expect(
          bloc.state.statusOf(AppPermission.location),
          AppPermissionStatus.denied,
        );
        expect(bloc.state.isSkipped(AppPermission.location), isTrue);
        verifyNever(
          () => permissions.request(permission: any(named: 'permission')),
        );
      },
    );

    blocTest<PermissionBloc, PermissionState>(
      'keeps it un-skipped when persisting fails',
      setUp: () => when(
        () => skips.markSkipped(permission: AppPermission.location),
      ).thenAnswer((_) async => const Left(failure)),
      build: build,
      act: (bloc) => bloc.add(const PermissionSkipped(AppPermission.location)),
      expect: () => const [PermissionState(error: failure)],
    );
  });

  group('PermissionSettingsOpened', () {
    blocTest<PermissionBloc, PermissionState>(
      'surfaces a failure to open the settings',
      setUp: () => when(
        () => permissions.openSettings(),
      ).thenAnswer((_) async => const Left(failure)),
      build: build,
      act: (bloc) => bloc.add(const PermissionSettingsOpened()),
      expect: () => const [PermissionState(error: failure)],
    );
  });

  test('needsAction only for a known, fixable status', () {
    const listener = AppPermission.notificationListener;
    expect(const PermissionState().needsAction(listener), isFalse);
    PermissionState withStatus(AppPermissionStatus status) =>
        PermissionState(statuses: {listener: status});
    expect(
      withStatus(AppPermissionStatus.denied).needsAction(listener),
      isTrue,
    );
    expect(
      withStatus(AppPermissionStatus.permanentlyDenied).needsAction(listener),
      isTrue,
    );
    expect(
      withStatus(AppPermissionStatus.granted).needsAction(listener),
      isFalse,
    );
    expect(
      withStatus(AppPermissionStatus.restricted).needsAction(listener),
      isFalse,
    );
  });
}
