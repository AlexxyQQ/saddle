import '../../../../core/error/typedef.dart';
import '../entities/ride_notice.dart';

abstract interface class IRideAssistRepository {
  Stream<RideNotice> notices();

  ResultFuture<void> acceptCall();

  ResultFuture<void> endCall();

  ResultFuture<String?> lastCallNumber({required Duration within});

  ResultFuture<void> sendSms({required String number, required String text});
}
