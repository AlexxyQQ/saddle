import 'package:freezed_annotation/freezed_annotation.dart';

part 'emergency_contact.freezed.dart';

@freezed
abstract class EmergencyContact with _$EmergencyContact {
  const factory EmergencyContact({
    required String id,
    required String name,
    required String number,
  }) = _EmergencyContact;
}
