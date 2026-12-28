import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/config/env/app_env.dart';

void main() {
  group('AppEnv.validate', () {
    test('accepts an absolute http(s) URL', () {
      expect(
        () => AppEnv.validate(url: 'https://api.example.com/v1/'),
        returnsNormally,
      );
      expect(
        () => AppEnv.validate(url: 'http://10.0.2.2:8080/api/v1/'),
        returnsNormally,
      );
    });

    test('fails fast with a fix hint when BASE_URL is empty', () {
      expect(
        () => AppEnv.validate(),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            allOf(contains('BASE_URL'), contains('--dart-define-from-file')),
          ),
        ),
      );
    });

    test('rejects relative URLs and other schemes', () {
      for (final url in ['api/v1', '/v1/', 'ftp://host/', 'https://']) {
        expect(() => AppEnv.validate(url: url), throwsStateError, reason: url);
      }
    });
  });

  group('AppEnv.normalizeBaseUrl', () {
    test('ensures a trailing slash so relative paths preserve segments', () {
      expect(
        AppEnv.normalizeBaseUrl(url: 'https://api.example.com/v1'),
        'https://api.example.com/v1/',
      );
      expect(
        AppEnv.normalizeBaseUrl(url: 'https://api.example.com/v1/'),
        'https://api.example.com/v1/',
      );
      expect(
        AppEnv.normalizeBaseUrl(url: 'https://api.example.com'),
        'https://api.example.com/',
      );
    });

    test('leaves empty or invalid strings unchanged', () {
      expect(AppEnv.normalizeBaseUrl(url: ''), '');
      expect(AppEnv.normalizeBaseUrl(url: '   '), '');
      expect(AppEnv.normalizeBaseUrl(url: 'not-a-url'), 'not-a-url');
    });
  });
}
