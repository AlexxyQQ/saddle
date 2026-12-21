abstract final class NetworkNames {
  static const String apiBaseUrl = 'apiBaseUrl';

  static const String refreshDio = 'refreshDio';
}

abstract final class RequestExtras {
  static const String skipAuth = 'skipAuth';

  static const String isRefreshRequest = 'isRefreshRequest';

  static const String retried = 'authRetried';

  static const String sessionGeneration = 'sessionGeneration';
}

abstract final class AuthHeader {
  static const String name = 'Authorization';
  static const String _scheme = 'Bearer ';

  static String bearer({required String token}) => '$_scheme$token';

  static String? tokenOf({required Map<String, Object?> headers}) {
    final value = headers[name];
    if (value is String && value.startsWith(_scheme)) {
      return value.substring(_scheme.length);
    }
    return null;
  }
}

final class ApiHostMatcher {
  ApiHostMatcher({required String baseUrl})
    : _base = baseUrl.trim().isEmpty ? null : Uri.tryParse(baseUrl.trim());

  final Uri? _base;

  bool matches(Uri uri) {
    final base = _base;
    if (base == null || base.host.isEmpty) {
      return false;
    }
    return uri.scheme.toLowerCase() == base.scheme.toLowerCase() &&
        uri.host.toLowerCase() == base.host.toLowerCase() &&
        uri.port == base.port;
  }
}
