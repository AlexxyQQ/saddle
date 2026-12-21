import '../../models/ride_event_model.dart';

abstract interface class IRideAssistPlatformDataSource {
  Stream<RideEventModel> events();

  Future<void> acceptCall();

  Future<void> endCall();

  Future<String?> lastCallNumber({required Duration within});

  Future<void> sendSms({required String number, required String text});
}
