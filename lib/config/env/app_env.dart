abstract final class AppEnv {
  static const String flavor = String.fromEnvironment(
    'FLAVOR',
    defaultValue: 'dev',
  );

  static const String baseUrl = String.fromEnvironment('BASE_URL');
  static const String googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  static const bool analyticsEnabled = bool.fromEnvironment(
    'ANALYTICS_ENABLED',
  );

  static const String analyticsApiUrl = String.fromEnvironment(
    'ANALYTICS_API_URL',
  );

  static const bool analyticsFirebaseEnabled = bool.fromEnvironment(
    'ANALYTICS_FIREBASE_ENABLED',
  );

  static const String devProxy = String.fromEnvironment('DEV_PROXY');
  static const bool devTrustSelfSignedCerts = bool.fromEnvironment(
    'DEV_TRUST_SELF_SIGNED_CERTS',
  );

  static void validate({String url = baseUrl}) {
    final uri = Uri.tryParse(url.trim());
    final valid =
        uri != null &&
        uri.host.isNotEmpty &&
        (uri.scheme == 'https' || uri.scheme == 'http');
    if (!valid) {
      throw StateError(
        'BASE_URL is missing or not an absolute http(s) URL (got "$url"). '
        'Run with --dart-define-from-file=env/<flavor>.json and set BASE_URL '
        '(see env/dev.example.json).',
      );
    }
  }
}
