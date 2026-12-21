import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart'
    show
        AttemptLightweightAuthenticationParameters,
        AuthenticateParameters,
        AuthenticationResults,
        AuthenticationTokenData,
        AuthorizationRequestDetails,
        ClientAuthorizationTokenData,
        ClientAuthorizationTokensForScopesParameters,
        GoogleSignInPlatform,
        GoogleSignInUserData,
        InitParameters;
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/remote/drive_client_config.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/remote/google_drive_auth_data_source.dart';
import 'package:saddle/features/vehicle_settings/data/helpers/drive_failure_mapper.dart';

class _Platform extends GoogleSignInPlatform with Mock {}

void main() {
  late GoogleSignInPlatform previous;
  late _Platform platform;
  late GoogleDriveAuthDataSource auth;

  setUpAll(() {
    registerFallbackValue(const InitParameters());
    registerFallbackValue(const AttemptLightweightAuthenticationParameters());
    registerFallbackValue(
      const ClientAuthorizationTokensForScopesParameters(
        request: AuthorizationRequestDetails(
          scopes: [],
          userId: null,
          email: null,
          promptIfUnauthorized: false,
        ),
      ),
    );
  });

  setUp(() {
    previous = GoogleSignInPlatform.instance;
    platform = _Platform();
    GoogleSignInPlatform.instance = platform;
    when(() => platform.init(any())).thenAnswer((_) async {});
    auth = GoogleDriveAuthDataSource(
      signIn: GoogleSignIn.instance,
      platform: platform,
      config: DriveClientConfig.android(
        webClientId: '1-a.apps.googleusercontent.com',
      ),
    );
  });

  tearDown(() => GoogleSignInPlatform.instance = previous);

  void answer({required String? token}) {
    when(() => platform.clientAuthorizationTokensForScopes(any())).thenAnswer(
      (_) async => token == null
          ? null
          : ClientAuthorizationTokenData(accessToken: token),
    );
  }

  test('Android authorizes the saved account without a prompt', () async {
    answer(token: 'fresh');

    final token = await auth.accessToken(
      interactive: false,
      account: 'rider@example.com',
    );

    expect(token, 'fresh');
    final parameters =
        verify(
              () => platform.clientAuthorizationTokensForScopes(captureAny()),
            ).captured.single
            as ClientAuthorizationTokensForScopesParameters;
    expect(parameters.request.email, 'rider@example.com');
    expect(parameters.request.promptIfUnauthorized, isFalse);
  });

  test('a silent request never prompts when access is gone', () async {
    answer(token: null);

    await expectLater(
      auth.accessToken(interactive: false, account: 'rider@example.com'),
      throwsA(isA<UnauthorizedException>()),
    );

    verify(() => platform.clientAuthorizationTokensForScopes(any())).called(1);
  });

  group('connect failures', () {
    Future<void> failWith(
      GoogleSignInExceptionCode code, {
      String? text,
    }) async {
      when(() => platform.supportsAuthenticate()).thenReturn(true);
      when(
        () => platform.authenticate(any()),
      ).thenThrow(GoogleSignInException(code: code, description: text));
      await auth.connect();
    }

    setUpAll(() => registerFallbackValue(const AuthenticateParameters()));

    test('a user cancel stays a cancellation', () {
      expect(
        failWith(GoogleSignInExceptionCode.canceled),
        throwsA(isA<RequestCancelledException>()),
      );
    });

    test('a client configuration error is reported as a setup problem', () {
      expect(
        failWith(GoogleSignInExceptionCode.clientConfigurationError),
        throwsA(
          isA<ValidationException>().having(
            (error) => error.statusCode,
            'statusCode',
            DriveFailureMapper.misconfigured,
          ),
        ),
      );
    });

    test('"No credential available" is reported as a setup problem', () {
      expect(
        failWith(
          GoogleSignInExceptionCode.unknownError,
          text: 'No credential available: DEVELOPER_ERROR',
        ),
        throwsA(isA<ValidationException>()),
      );
    });

    test('other unknown errors stay a generic sign-in failure', () {
      expect(
        failWith(GoogleSignInExceptionCode.unknownError, text: 'boom'),
        throwsA(isA<PermissionException>()),
      );
    });
  });

  group('iOS', () {
    const client = '1-a.apps.googleusercontent.com';

    setUp(() {
      auth = GoogleDriveAuthDataSource(
        signIn: GoogleSignIn.instance,
        platform: platform,
        config: DriveClientConfig.ios(
          iosClientId: client,
          infoPlist: latin1.encode('${DriveClientConfig.reversedPrefix}1-a'),
        ),
      );
    });

    test('starts the SDK with the iOS client id and no server id', () async {
      when(
        () => platform.attemptLightweightAuthentication(any()),
      ).thenAnswer((_) async => null);

      await auth.restore();

      final parameters =
          verify(() => platform.init(captureAny())).captured.single
              as InitParameters;
      expect(parameters.clientId, client);
      expect(parameters.serverClientId, isNull);
    });

    test('restores the previous sign-in without a prompt', () async {
      when(() => platform.attemptLightweightAuthentication(any())).thenAnswer(
        (_) async => const AuthenticationResults(
          user: GoogleSignInUserData(email: 'rider@example.com', id: '1'),
          authenticationTokens: AuthenticationTokenData(idToken: null),
        ),
      );

      expect(await auth.restore(), 'rider@example.com');
    });

    test(
      'a silent token request lets the SDK find the signed-in user',
      () async {
        answer(token: 'fresh');

        final token = await auth.accessToken(
          interactive: false,
          account: 'rider@example.com',
        );

        expect(token, 'fresh');
        final parameters =
            verify(
                  () =>
                      platform.clientAuthorizationTokensForScopes(captureAny()),
                ).captured.single
                as ClientAuthorizationTokensForScopesParameters;
        expect(parameters.request.promptIfUnauthorized, isFalse);
        expect(parameters.request.userId, isNull);
        expect(parameters.request.scopes, GoogleDriveAuthDataSource.scopes);
      },
    );
  });
}
