import 'entities/phone_status.dart';

abstract interface class IPhoneStatusSource {
  Future<PhoneStatus> read();
}
