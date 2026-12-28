import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../../../error/app_exception.dart';
import '../../../../error/failure.dart';

@lazySingleton
class AnalyticsSanitizer {
  const AnalyticsSanitizer();

  static const int maxNameLength = 40;
  static const int maxValueLength = 100;
  static const int maxParameters = 25;
  static const int maxUserIdLength = 128;

  static const Set<String> blockedKeySegments = {
    'address',
    'auth',
    'authorization',
    'account',
    'birthday',
    'body',
    'card',
    'city',
    'comment',
    'content',
    'cookie',
    'country',
    'cvv',
    'description',
    'dob',
    'email',
    'first',
    'iban',
    'ip',
    'jwt',
    'last',
    'lat',
    'latitude',
    'lng',
    'location',
    'longitude',
    'mail',
    'message',
    'name',
    'note',
    'pass',
    'passwd',
    'password',
    'phone',
    'pin',
    'query',
    'secret',
    'session',
    'ssn',
    'street',
    'text',
    'title',
    'token',
    'uri',
    'url',
    'username',
    'zip',
  };

  static const List<String> _blockedSuffixes = [
    'name',
    'email',
    'phone',
    'password',
    'token',
    'address',
  ];

  static const int maxNumericDigits = 9;

  static const Set<String> derivedSuffixes = {
    'count',
    'empty',
    'length',
    'present',
    'size',
  };
  static const Set<String> derivedPrefixes = {'has', 'is'};

  static const List<String> _reservedPrefixes = ['firebase_', 'google_', 'ga_'];

  static final RegExp _camelBoundary = RegExp('(?<=[a-z0-9])(?=[A-Z])');
  static final RegExp _notNameChar = RegExp('[^a-z0-9_]+');
  static final RegExp _repeatedUnderscore = RegExp('_+');
  static final RegExp _notScreenChar = RegExp('[^A-Za-z0-9_]+');
  static final RegExp _localizationKey = RegExp(
    r'^[A-Za-z0-9_]+(\.[A-Za-z0-9_]+)+$',
  );
  static final RegExp _opaqueId = RegExp(r'^[A-Za-z0-9_\-:.]+$');
  static final RegExp _opaqueToken = RegExp(r'[A-Za-z0-9+/_\-]{32,}');
  static final RegExp _phoneLikeId = RegExp(r'^(\+\d{7,}|\d+([-.]\d+){2,})$');
  static final List<RegExp> _personalValues = [
    RegExp(r'[^@\s]+@[^@\s]+\.[^@\s]+'),
    RegExp(r'\+\d[\d\s\-().]{5,}\d'),
    RegExp(r'\(\d{2,4}\)[\s\-.]?\d[\d\s\-.]{3,}\d'),
    RegExp(r'\d{2,4}([\s\-.]\d{2,6}){2,}'),
    RegExp(r'eyJ[A-Za-z0-9_\-]+\.'),
    RegExp(r'\bbearer\s', caseSensitive: false),
    RegExp(r'[a-z][a-z0-9+.\-]*://', caseSensitive: false),
  ];

  String? eventName({required String raw}) {
    var name = raw
        .trim()
        .replaceAll(_camelBoundary, '_')
        .toLowerCase()
        .replaceAll(_notNameChar, '_')
        .replaceAll(_repeatedUnderscore, '_');
    name = _trimUnderscores(name);
    if (name.isEmpty) {
      return null;
    }
    if (!RegExp('^[a-z]').hasMatch(name) ||
        _reservedPrefixes.any(name.startsWith)) {
      name = 'app_$name';
    }
    return _trimUnderscores(_truncate(name, maxNameLength));
  }

  String? screenName({required String raw}) {
    if (_personalValues.any((p) => p.hasMatch(raw))) {
      return null;
    }
    final name = _truncate(raw.replaceAll(_notScreenChar, ''), maxValueLength);
    return name.isEmpty ? null : name;
  }

  Map<String, Object> parameters({required Map<String, Object?> raw}) {
    final result = <String, Object>{};
    for (final entry in raw.entries) {
      if (result.length >= maxParameters) {
        break;
      }
      final key = eventName(raw: entry.key);
      if (key == null) {
        continue;
      }
      final value = _value(entry.value);
      if (value == null || (_isBlockedKey(key) && !_isDerived(key, value))) {
        continue;
      }
      result[key] = value;
    }
    return result;
  }

  String? userId({required String raw}) {
    final id = raw.trim();
    if (id.isEmpty ||
        id.length > maxUserIdLength ||
        !_opaqueId.hasMatch(id) ||
        id.contains('@') ||
        _phoneLikeId.hasMatch(id)) {
      return null;
    }
    return id;
  }

  Map<String, Object> describeError({required Object error}) {
    if (error is Failure) {
      return {
        'error_type': 'failure_${error.type.name}',
        'status_code': ?error.statusCode,
        if (_localizationKey.hasMatch(error.messageKey) &&
            error.messageKey.length <= maxValueLength)
          'error_key': error.messageKey,
      };
    }
    return {'error_type': _errorCategory(error)};
  }

  static String _errorCategory(Object error) => switch (error) {
    NetworkException() => 'app_network',
    RequestTimeoutException() => 'app_timeout',
    RequestCancelledException() => 'app_cancelled',
    UnauthorizedException() => 'app_unauthorized',
    ForbiddenException() => 'app_forbidden',
    NotFoundException() => 'app_not_found',
    ValidationException() => 'app_validation',
    ServerException() => 'app_server',
    ParseException() => 'app_parse',
    StorageException() => 'app_storage',
    CacheMissException() => 'app_cache_miss',
    PermissionException() => 'app_permission',
    UnknownException() => 'app_unknown',
    TimeoutException() => 'timeout',
    FormatException() => 'format',
    StateError() => 'state',
    ArgumentError() => 'argument',
    UnsupportedError() => 'unsupported',
    FlutterError() => 'flutter',
    AssertionError() => 'assertion',
    TypeError() => 'type',
    _ => 'unknown',
  };

  bool _isBlockedKey(String key) => key
      .split('_')
      .any(
        (segment) =>
            blockedKeySegments.contains(segment) ||
            _blockedSuffixes.any(
              (suffix) =>
                  segment.length > suffix.length && segment.endsWith(suffix),
            ),
      );

  bool _isDerived(String key, Object value) {
    if (value is! num && value is! bool) {
      return false;
    }
    final segments = key.split('_');
    return derivedSuffixes.contains(segments.last) ||
        derivedPrefixes.contains(segments.first);
  }

  Object? _value(Object? value) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      if (!value.isFinite || _digitCount(value) > maxNumericDigits) {
        return null;
      }
      return value;
    }
    if (value is Enum) {
      return value.name;
    }
    if (value is String) {
      final text = value.trim();
      if (text.isEmpty ||
          text.length > maxValueLength ||
          _opaqueToken.hasMatch(text) ||
          _personalValues.any((p) => p.hasMatch(text))) {
        return null;
      }
      return text;
    }
    return null;
  }

  static int _digitCount(num value) => value.abs().truncate().toString().length;

  static String _truncate(String value, int max) =>
      value.length <= max ? value : value.substring(0, max);

  static String _trimUnderscores(String value) {
    var start = 0;
    var end = value.length;
    while (start < end && value[start] == '_') {
      start++;
    }
    while (end > start && value[end - 1] == '_') {
      end--;
    }
    return value.substring(start, end);
  }
}
