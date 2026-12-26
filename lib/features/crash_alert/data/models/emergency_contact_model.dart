import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/emergency_contact.dart';

part 'emergency_contact_model.freezed.dart';
part 'emergency_contact_model.g.dart';

@freezed
abstract class EmergencyContactModel with _$EmergencyContactModel {
  const EmergencyContactModel._();

  const factory EmergencyContactModel({
    required String id,
    required String name,
    required String number,
  }) = _EmergencyContactModel;

  factory EmergencyContactModel.fromJson(Map<String, dynamic> json) =>
      _$EmergencyContactModelFromJson(json);

  factory EmergencyContactModel.fromEntity({
    required EmergencyContact contact,
  }) => EmergencyContactModel(
    id: contact.id,
    name: contact.name,
    number: contact.number,
  );

  EmergencyContact toEntity() =>
      EmergencyContact(id: id, name: name, number: number);
}
