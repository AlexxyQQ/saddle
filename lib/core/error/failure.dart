import 'package:equatable/equatable.dart';

import 'enums/failure_type.dart';

export 'enums/failure_type.dart';

final class Failure extends Equatable {
  const Failure({
    required this.messageKey,
    this.serverMessage,
    this.type = FailureType.unknown,
    this.statusCode,
    this.fieldErrors = const {},
  });

  const Failure.unknown()
    : messageKey = unknownMessageKey,
      serverMessage = null,
      type = FailureType.unknown,
      statusCode = null,
      fieldErrors = const {};

  const Failure.validation({
    required this.messageKey,
    this.serverMessage,
    this.statusCode,
    this.fieldErrors = const {},
  }) : type = FailureType.validation;

  static const String unknownMessageKey = 'common.errors.somethingWentWrong';

  final String messageKey;

  final String? serverMessage;

  final FailureType type;

  final int? statusCode;

  final Map<String, String> fieldErrors;

  @override
  List<Object?> get props => [
    messageKey,
    serverMessage,
    type,
    statusCode,
    fieldErrors,
  ];

  @override
  String toString() =>
      'Failure(type: $type, statusCode: $statusCode, messageKey: $messageKey)';
}
