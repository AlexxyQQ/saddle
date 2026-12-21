import 'enums/vehicle_call_state.dart';

abstract interface class ICallActivity {
  VehicleCallState get state;

  bool get onScreen;

  Stream<VehicleCallState> get changes;

  void update({required VehicleCallState state});

  void dismiss();
}
