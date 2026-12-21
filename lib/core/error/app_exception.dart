import 'enums/bluetooth_failure_reason.dart';

export 'enums/bluetooth_failure_reason.dart';

part 'bluetooth_exception.dart';

sealed class AppException implements Exception {
  const AppException({this.debugMessage, this.cause});

  final String? debugMessage;
  final Object? cause;

  @override
  String toString() => '$runtimeType(${debugMessage ?? ''})';
}

final class NetworkException extends AppException {
  const NetworkException({super.debugMessage, super.cause});
}

final class BadCertificateException extends AppException {
  const BadCertificateException({super.debugMessage, super.cause});
}

final class RequestTimeoutException extends AppException {
  const RequestTimeoutException({super.debugMessage, super.cause});
}

final class RequestCancelledException extends AppException {
  const RequestCancelledException({super.debugMessage, super.cause});
}

final class UnauthorizedException extends AppException {
  const UnauthorizedException({super.debugMessage, super.cause});
}

final class ForbiddenException extends AppException {
  const ForbiddenException({super.debugMessage, super.cause});
}

final class NotFoundException extends AppException {
  const NotFoundException({super.debugMessage, super.cause});
}

final class ValidationException extends AppException {
  const ValidationException({
    this.statusCode = 400,
    this.serverMessage,
    this.fieldErrors = const {},
    super.debugMessage,
    super.cause,
  });

  final int statusCode;

  final String? serverMessage;
  final Map<String, String> fieldErrors;
}

final class ServerException extends AppException {
  const ServerException({
    required this.statusCode,
    this.serverMessage,
    super.debugMessage,
    super.cause,
  });

  final int statusCode;

  final String? serverMessage;
}

final class ParseException extends AppException {
  const ParseException({super.debugMessage, super.cause});
}

final class StorageException extends AppException {
  const StorageException({super.debugMessage, super.cause});
}

final class CacheMissException extends AppException {
  const CacheMissException({super.debugMessage, super.cause});
}

final class PermissionException extends AppException {
  const PermissionException({super.debugMessage, super.cause});
}

final class UnknownException extends AppException {
  const UnknownException({super.debugMessage, super.cause});
}
