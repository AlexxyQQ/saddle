import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/sms_delivery_status.dart';
import 'emergency_contact.dart';

part 'contact_delivery.freezed.dart';

@freezed
abstract class ContactDelivery with _$ContactDelivery {
  const factory ContactDelivery({
    required EmergencyContact contact,
    @Default(SmsDeliveryStatus.pending) SmsDeliveryStatus status,
  }) = _ContactDelivery;
}
