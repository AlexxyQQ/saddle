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
  static const String _lowerName = 'authorization';
  static const String _scheme = 'Bearer ';

  static String bearer({required String token}) => '$_scheme$token';

  static bool isPresent({required Map<String, Object?> headers}) =>
      headers.keys.any((key) => key.toLowerCase() == _lowerName);

  static String? tokenOf({required Map<String, Object?> headers}) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == _lowerName) {
        final value = entry.value;
        if (value is String && value.startsWith(_scheme)) {
          return value.substring(_scheme.length);
        }
        return null;
      }
    }
    return null;
  }

  static Map<String, Object?> withBearer({
    required Map<String, Object?> headers,
    required String token,
  }) => {
    for (final entry in headers.entries)
      if (entry.key.toLowerCase() != _lowerName) entry.key: entry.value,
    name: bearer(token: token),
  };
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
