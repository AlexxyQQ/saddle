final class RedactedError implements Exception {
  const RedactedError({required this.typeName, required this.message});

  final String typeName;
  final String message;

  @override
  String toString() => '$typeName: $message';
}
