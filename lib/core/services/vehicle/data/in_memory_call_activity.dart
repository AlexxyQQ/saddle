import 'dart:async';

import 'package:injectable/injectable.dart';

import '../domain/call_activity.dart';
import '../domain/enums/vehicle_call_state.dart';

@LazySingleton(as: ICallActivity)
class InMemoryCallActivity implements ICallActivity {
  final _changes = StreamController<VehicleCallState>.broadcast(sync: true);
  VehicleCallState _state = VehicleCallState.idle;
  bool _dismissed = false;

  @override
  VehicleCallState get state => _state;

  @override
  bool get onScreen =>
      !_dismissed &&
      (_state == VehicleCallState.ringing ||
          _state == VehicleCallState.accepted);

  @override
  Stream<VehicleCallState> get changes => _changes.stream;

  @override
  void update({required VehicleCallState state}) {
    if (_state == state) {
      return;
    }
    _state = state;
    _dismissed = false;
    _changes.add(state);
  }

  @override
  void dismiss() {
    if (!onScreen) {
      return;
    }
    _dismissed = true;
    _changes.add(_state);
  }
}
