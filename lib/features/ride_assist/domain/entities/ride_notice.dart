import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/services/vehicle/domain/entities/message_counts.dart';
import '../../../../core/services/vehicle/domain/entities/nav_step.dart';

part 'ride_notice.freezed.dart';

@freezed
sealed class RideNotice with _$RideNotice {
  const factory RideNotice.navigation({
    required String key,
    required NavStep step,
  }) = RideNavigationNotice;

  const factory RideNotice.navigationRemoved({required String key}) =
      RideNavigationRemovedNotice;

  const factory RideNotice.navigationEnded() = RideNavigationEndedNotice;

  const factory RideNotice.incomingCall({required String caller}) =
      RideIncomingCallNotice;

  const factory RideNotice.callActive({String? caller}) = RideCallActiveNotice;

  const factory RideNotice.callEnded() = RideCallEndedNotice;

  const factory RideNotice.phoneRinging({String? number, String? name}) =
      RidePhoneRingingNotice;

  const factory RideNotice.phoneOffhook({
    String? number,
    String? name,
    @Default(false) bool outgoing,
  }) = RidePhoneOffhookNotice;

  const factory RideNotice.phoneIdle() = RidePhoneIdleNotice;

  const factory RideNotice.messageCounts({required MessageCounts counts}) =
      RideMessageCountsNotice;

  const factory RideNotice.smsReceived({required String sender}) =
      RideSmsReceivedNotice;
}
