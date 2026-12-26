import 'package:freezed_annotation/freezed_annotation.dart';

part 'add_contact_params.freezed.dart';

@freezed
abstract class AddContactParams with _$AddContactParams {
  const factory AddContactParams({
    required String name,
    required String number,
  }) = _AddContactParams;
}
