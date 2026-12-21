import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/ride_assist/data/data_sources/remote/ride_assist_platform_data_source.dart';
import 'package:saddle/features/ride_assist/data/models/ride_event_model.dart';
import 'package:saddle/features/ride_assist/data/repositories/ride_assist_repository_impl.dart';
import 'package:saddle/features/ride_assist/domain/entities/ride_notice.dart';

class _MockPlatform extends Mock implements IRideAssistPlatformDataSource {}

void main() {
  late _MockPlatform platform;
  late RideAssistRepositoryImpl repository;

  setUp(() {
    platform = _MockPlatform();
    repository = RideAssistRepositoryImpl(platform: platform);
  });

  test('notices flatten events into entities', () async {
    when(platform.events).thenAnswer(
      (_) => Stream.fromIterable(const [
        RideEventModel(type: RideEventModel.typeSnapshot),
        RideEventModel(type: RideEventModel.typePhone, state: 'offhook'),
      ]),
    );
    expect(await repository.notices().toList(), const [
      RideNotice.navigationEnded(),
      RideNotice.callEnded(),
      RideNotice.phoneIdle(),
      RideNotice.phoneOffhook(),
    ]);
  });

  test('call actions succeed', () async {
    when(platform.acceptCall).thenAnswer((_) async {});
    when(platform.endCall).thenAnswer((_) async {});
    when(
      () => platform.sendSms(number: '1', text: 'x'),
    ).thenAnswer((_) async {});
    when(
      () => platform.lastCallNumber(within: const Duration(minutes: 2)),
    ).thenAnswer((_) async => '1');
    expect((await repository.acceptCall()).isRight(), isTrue);
    expect((await repository.endCall()).isRight(), isTrue);
    expect(
      (await repository.sendSms(number: '1', text: 'x')).isRight(),
      isTrue,
    );
    expect(
      (await repository.lastCallNumber(
        within: const Duration(minutes: 2),
      )).getRight().toNullable(),
      '1',
    );
  });

  test('errors become failures', () async {
    when(platform.acceptCall).thenThrow(const PermissionException());
    when(platform.endCall).thenThrow(const UnknownException());
    expect(
      (await repository.acceptCall()).getLeft().toNullable()?.type,
      FailureType.permission,
    );
    expect(
      (await repository.endCall()).getLeft().toNullable()?.type,
      FailureType.unknown,
    );
  });
}
