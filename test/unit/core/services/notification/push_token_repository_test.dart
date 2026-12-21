import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/config/constants/api/api_paths.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/network/api_client.dart';
import 'package:saddle/core/services/notification/data/push_token_repository_impl.dart';

class _MockApiClient extends Mock implements IApiClient {}

void main() {
  late _MockApiClient api;
  late PushTokenRepositoryImpl repository;

  setUp(() {
    api = _MockApiClient();
    repository = PushTokenRepositoryImpl(api: api);
  });

  test('register POSTs the token to the push-token endpoint', () async {
    when(
      () => api.post<void>(
        any(),
        body: any(named: 'body'),
        decode: any(named: 'decode'),
      ),
    ).thenAnswer((_) async {});

    final result = await repository.register(token: 't');

    expect(result.isRight(), isTrue);
    final body =
        verify(
              () => api.post<void>(
                ApiPaths.pushToken,
                body: captureAny(named: 'body'),
                decode: any(named: 'decode'),
              ),
            ).captured.single
            as Map<String, Object?>;
    expect(body['token'], 't');
    expect(body['platform'], 'android');
  });

  test('unregister maps API errors to a Failure', () async {
    when(
      () => api.delete<void>(
        any(),
        body: any(named: 'body'),
        decode: any(named: 'decode'),
      ),
    ).thenThrow(const UnauthorizedException());

    final result = await repository.unregister(token: 't');

    expect(result.getLeft().toNullable()?.type, FailureType.unauthorized);
  });
}
