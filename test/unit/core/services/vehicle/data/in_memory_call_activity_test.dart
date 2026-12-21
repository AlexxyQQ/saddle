import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_call_activity.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_call_state.dart';

void main() {
  test('starts idle and reports only real changes', () {
    final activity = InMemoryCallActivity();
    final changes = <VehicleCallState>[];
    activity.changes.listen(changes.add);
    expect(activity.state, VehicleCallState.idle);
    activity
      ..update(state: VehicleCallState.ringing)
      ..update(state: VehicleCallState.ringing)
      ..update(state: VehicleCallState.accepted)
      ..update(state: VehicleCallState.ended);
    expect(changes, [
      VehicleCallState.ringing,
      VehicleCallState.accepted,
      VehicleCallState.ended,
    ]);
    expect(activity.state, VehicleCallState.ended);
  });

  test('the call screen is up while ringing or accepted until dismissed', () {
    final activity = InMemoryCallActivity();
    expect(activity.onScreen, isFalse);
    activity.update(state: VehicleCallState.ringing);
    expect(activity.onScreen, isTrue);
    activity.update(state: VehicleCallState.accepted);
    expect(activity.onScreen, isTrue);
    final changes = <VehicleCallState>[];
    activity.changes.listen(changes.add);
    activity
      ..dismiss()
      ..dismiss();
    expect(activity.onScreen, isFalse);
    expect(changes, [VehicleCallState.accepted]);
    activity.update(state: VehicleCallState.ringing);
    expect(activity.onScreen, isTrue);
    activity.update(state: VehicleCallState.ended);
    expect(activity.onScreen, isFalse);
  });
}
