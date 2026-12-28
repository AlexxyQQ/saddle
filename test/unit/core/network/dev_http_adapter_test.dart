import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/network/dev_http_adapter_io.dart';

void main() {
  group('createDevHttpClientAdapter', () {
    test('returns null outside debug mode', () {
      expect(
        createDevHttpClientAdapter(
          baseUrl: 'https://api.example.com/',
          isDebug: false,
          proxy: '127.0.0.1:8888',
          trustSelfSigned: true,
        ),
        isNull,
      );
    });

    test('returns null when neither proxy nor self-signed is enabled', () {
      expect(
        createDevHttpClientAdapter(baseUrl: 'https://api.example.com/'),
        isNull,
      );
    });

    test('returns an adapter in debug mode when proxy or trust is set', () {
      expect(
        createDevHttpClientAdapter(
          baseUrl: 'https://api.example.com/',
          proxy: '127.0.0.1:8888',
        ),
        isNotNull,
      );
      expect(
        createDevHttpClientAdapter(
          baseUrl: 'https://api.example.com/',
          trustSelfSigned: true,
        ),
        isNotNull,
      );
    });
  });

  group('matchesDevCertificateHost', () {
    test('matches exact host case-insensitively and port', () {
      expect(
        matchesDevCertificateHost(
          baseUrl: 'https://api.example.com:8443/v1/',
          host: 'API.EXAMPLE.COM',
          port: 8443,
        ),
        isTrue,
      );
      expect(
        matchesDevCertificateHost(
          baseUrl: 'https://api.example.com/v1/',
          host: 'api.example.com',
          port: 443,
        ),
        isTrue,
      );
    });

    test('rejects mismatched port, mismatched host, or empty api host', () {
      expect(
        matchesDevCertificateHost(
          baseUrl: 'https://api.example.com:8443/v1/',
          host: 'api.example.com',
          port: 443,
        ),
        isFalse,
      );
      expect(
        matchesDevCertificateHost(
          baseUrl: 'https://api.example.com/v1/',
          host: 'evil.example.com',
          port: 443,
        ),
        isFalse,
      );
      expect(
        matchesDevCertificateHost(baseUrl: 'https://', host: '', port: 443),
        isFalse,
      );
      expect(
        matchesDevCertificateHost(
          baseUrl: '',
          host: 'api.example.com',
          port: 443,
        ),
        isFalse,
      );
    });
  });
}
