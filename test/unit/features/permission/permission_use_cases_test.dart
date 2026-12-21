import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/features/permission/domain/enums/app_permission.dart';
import 'package:saddle/features/permission/domain/enums/app_permission_status.dart';
import 'package:saddle/features/permission/domain/repositories/permission_repository.dart';
import 'package:saddle/features/permission/domain/repositories/permission_skip_repository.dart';
import 'package:saddle/features/permission/domain/usecases/check_location_service_use_case.dart';
import 'package:saddle/features/permission/domain/usecases/check_permission_use_case.dart';
import 'package:saddle/features/permission/domain/usecases/is_permission_skipped_use_case.dart';
import 'package:saddle/features/permission/domain/usecases/mark_permission_skipped_use_case.dart';
import 'package:saddle/features/permission/domain/usecases/open_location_settings_use_case.dart';
import 'package:saddle/features/permission/domain/usecases/open_permission_settings_use_case.dart';
import 'package:saddle/features/permission/domain/usecases/request_permission_use_case.dart';

class _MockPermissions extends Mock implements IPermissionRepository {}

class _MockSkips extends Mock implements IPermissionSkipRepository {}

void main() {
  late _MockPermissions permissions;
  late _MockSkips skips;
  const target = AppPermission.location;

  setUp(() {
    permissions = _MockPermissions();
    skips = _MockSkips();
  });

  test('check and request forward the permission', () async {
    when(
      () => permissions.check(permission: target),
    ).thenAnswer((_) async => const Right(AppPermissionStatus.granted));
    when(
      () => permissions.request(permission: target),
    ).thenAnswer((_) async => const Right(AppPermissionStatus.denied));

    final checked = await CheckPermissionUseCase(repository: permissions)(
      permission: target,
    );
    final requested = await RequestPermissionUseCase(repository: permissions)(
      permission: target,
    );

    expect(checked.toNullable(), AppPermissionStatus.granted);
    expect(requested.toNullable(), AppPermissionStatus.denied);
  });

  test('openSettings forwards', () async {
    when(
      () => permissions.openSettings(),
    ).thenAnswer((_) async => const Right(true));

    final opened = await OpenPermissionSettingsUseCase(
      repository: permissions,
    )();

    expect(opened.toNullable(), isTrue);
  });

  test('location service use cases forward', () async {
    when(
      () => permissions.isLocationServiceEnabled(),
    ).thenAnswer((_) async => const Right(false));
    when(
      () => permissions.openLocationSettings(),
    ).thenAnswer((_) async => const Right(true));

    final enabled = await CheckLocationServiceUseCase(
      repository: permissions,
    )();
    final opened = await OpenLocationSettingsUseCase(repository: permissions)();

    expect(enabled.toNullable(), isFalse);
    expect(opened.toNullable(), isTrue);
  });

  test('skip use cases forward the permission', () async {
    when(() => skips.isSkipped(permission: target)).thenReturn(true);
    when(
      () => skips.markSkipped(permission: target),
    ).thenAnswer((_) async => const Right(null));

    expect(
      IsPermissionSkippedUseCase(repository: skips)(permission: target),
      isTrue,
    );
    await MarkPermissionSkippedUseCase(repository: skips)(permission: target);
    verify(() => skips.markSkipped(permission: target)).called(1);
  });
}
