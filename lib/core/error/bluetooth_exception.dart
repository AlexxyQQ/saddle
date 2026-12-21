part of 'app_exception.dart';

final class BluetoothException extends AppException {
  const BluetoothException({
    required this.reason,
    super.debugMessage,
    super.cause,
  });

  final BluetoothFailureReason reason;
}
