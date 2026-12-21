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
import 'package:saddle/features/permission/presentation/routes/permission_gate.dart';

class _MockPermissionRepository extends Mock implements IPermissionRepository {}

class _MockSkipRepository extends Mock implements IPermissionSkipRepository {}

void main() {
  late _MockPermissionRepository permissions;
  late _MockSkipRepository skips;
  late PermissionGate gate;

  const target = AppPermission.location;

  setUp(() {
    permissions = _MockPermissionRepository();
    skips = _MockSkipRepository();
    gate = PermissionGate(
      check: CheckPermissionUseCase(repository: permissions),
      isSkipped: IsPermissionSkippedUseCase(repository: skips),
    );
    when(() => skips.isSkipped(permission: target)).thenReturn(false);
  });

  void stubStatus(AppPermissionStatus status) => when(
    () => permissions.check(permission: target),
  ).thenAnswer((_) async => Right(status));

  test('granted: proceed', () async {
    stubStatus(AppPermissionStatus.granted);
    expect(await gate.canProceed(permission: target), isTrue);
  });

  test('limited: proceed', () async {
    stubStatus(AppPermissionStatus.limited);
    expect(await gate.canProceed(permission: target), isTrue);
  });

  test('denied and not skipped: blocked', () async {
    stubStatus(AppPermissionStatus.denied);
    expect(await gate.canProceed(permission: target), isFalse);
  });

  test('skipped: proceed without querying the OS', () async {
    when(() => skips.isSkipped(permission: target)).thenReturn(true);
    expect(await gate.canProceed(permission: target), isTrue);
    verifyNever(() => permissions.check(permission: target));
  });

  test('skipped but allowIfSkipped=false: uses the real status', () async {
    when(() => skips.isSkipped(permission: target)).thenReturn(true);
    stubStatus(AppPermissionStatus.denied);
    expect(
      await gate.canProceed(permission: target, allowIfSkipped: false),
      isFalse,
    );
  });

  test('failure: blocked', () async {
    when(
      () => permissions.check(permission: target),
    ).thenAnswer((_) async => const Left(Failure.unknown()));
    expect(await gate.canProceed(permission: target), isFalse);
  });
}
