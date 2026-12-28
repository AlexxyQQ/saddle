abstract final class LogRedactor {
  static const String mask = '<redacted>';
  static const int maxLength = 16384;
  static const String truncationMarker = '...<truncated>';

  static const Set<String> sensitiveHeaders = {
    'authorization',
    'proxy-authorization',
    'cookie',
    'set-cookie',
    'x-api-key',
  };

  static const Set<String> _secretWords = {
    'password',
    'passwd',
    'pwd',
    'passcode',
    'secret',
    'credential',
    'credentials',
    'token',
    'authorization',
    'cookie',
    'session',
    'sid',
    'otp',
    'pin',
    'signature',
    'jwt',
    'apikey',
    'sessionid',
  };

  static const List<String> _secretSuffixes = [
    'token',
    'secret',
    'password',
    'passwd',
    'apikey',
    'sessionid',
  ];

  static const Set<String> _secretPairs = {
    'apikey',
    'sessionid',
    'privatekey',
    'accesskey',
    'secretkey',
  };

  static final RegExp _words = RegExp(r'[A-Z]+(?![a-z])|[A-Z]?[a-z]+|[0-9]+');

  static final RegExp _userInfo = RegExp(
    r'([A-Za-z][A-Za-z0-9+.\-]{0,31}://)[^/\s@]{1,256}@',
  );

  static final RegExp _keySeparator = RegExp(
    r'''(?<![A-Za-z0-9_-])(\\?["']?)([A-Za-z0-9_-]{1,64})(\\?["']?)([ \t]*[:=][ \t]*)''',
  );

  static const String _quoted =
      r'''\\"[^"\\]*\\"|"(?:[^"\\]|\\.)*"?|'(?:[^'\\]|\\.)*'?''';

  static final RegExp _value = RegExp(
    '$_quoted|(?:(?:Bearer|Basic)[ \\t]+)?[^\\s,;&"\'}\\]\\\\]+',
    caseSensitive: false,
  );

  static final RegExp _cookieValue = RegExp('$_quoted|[^\\r\\n"\'}\\]\\\\]+');

  static final RegExp _bearer = RegExp(
    r'\b(Bearer|Basic)\s+(?=[A-Za-z0-9\-._~+/]*[0-9\-._~+/])[A-Za-z0-9\-._~+/]{8,}=*',
    caseSensitive: false,
  );

  static final RegExp _jwt = RegExp(
    r'\beyJ[A-Za-z0-9_-]{5,256}\.[A-Za-z0-9_-]{5,4096}\.[A-Za-z0-9_-]{0,1024}',
  );

  static String redact(String input) {
    if (input.isEmpty) {
      return input;
    }
    var text = input.length > maxLength
        ? '${input.substring(0, maxLength)}$truncationMarker'
        : input;
    text = text.replaceAllMapped(_userInfo, (m) => '${m.group(1)}$mask@');
    text = _redactKeyValues(text);
    return text
        .replaceAllMapped(_bearer, (m) => '${m.group(1)} $mask')
        .replaceAll(_jwt, mask);
  }

  static String _redactKeyValues(String text) {
    final out = StringBuffer();
    var cursor = 0;
    for (final m in _keySeparator.allMatches(text)) {
      if (m.start < cursor) {
        continue;
      }
      final key = m.group(2)!;
      if (!_isSensitive(key, urlParam: _isUrlParam(text, m.start))) {
        continue;
      }
      final isCookie = key.toLowerCase().contains('cookie');
      final value = (isCookie ? _cookieValue : _value).matchAsPrefix(
        text,
        m.end,
      );
      if (value == null) {
        continue;
      }
      final raw = value.group(0)!;
      final quote = raw.startsWith(r'\"')
          ? r'\"'
          : (raw.startsWith('"') || raw.startsWith("'"))
          ? raw[0]
          : '';
      out
        ..write(text.substring(cursor, m.end))
        ..write('$quote$mask$quote');
      cursor = value.end;
    }
    out.write(text.substring(cursor));
    return out.toString();
  }

  static bool _isUrlParam(String text, int start) =>
      start > 0 && (text[start - 1] == '?' || text[start - 1] == '&');

  static bool _isSensitive(String key, {required bool urlParam}) {
    final words = _words
        .allMatches(key)
        .map((m) => m.group(0)!.toLowerCase())
        .toList();
    if (urlParam && words.length == 1 && words.first == 'code') {
      return true;
    }
    for (var i = 0; i < words.length; i++) {
      final word = words[i];
      if (_secretWords.contains(word) || _secretSuffixes.any(word.endsWith)) {
        return true;
      }
      if (i + 1 < words.length && _secretPairs.contains(word + words[i + 1])) {
        return true;
      }
    }
    return false;
  }

  static Map<String, Object?> redactHeaders(Map<String, Object?> headers) {
    return {
      for (final entry in headers.entries)
        entry.key:
            sensitiveHeaders.contains(entry.key.toLowerCase()) ||
                _isSensitive(entry.key, urlParam: false)
            ? mask
            : entry.value,
    };
  }
}
