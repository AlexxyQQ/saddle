enum SmsDeliveryStatus {
  pending,
  sent,
  permissionDenied,
  noSim,
  noService,
  failed;

  bool get isSent => this == sent;

  bool get isFailure => this != pending && this != sent;

  static SmsDeliveryStatus parse({required String? code}) => switch (code) {
    'sent' => sent,
    'no_permission' => permissionDenied,
    'no_sim' => noSim,
    'no_service' || 'radio_off' => noService,
    _ => failed,
  };
}
