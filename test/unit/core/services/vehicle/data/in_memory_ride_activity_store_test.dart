import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_ride_activity_store.dart';
import 'package:saddle/core/services/vehicle/domain/entities/ride_activity.dart';
import 'package:saddle/core/services/vehicle/domain/enums/ride_location_state.dart';

void main() {
  test('starts off and reports only real changes', () {
    final store = InMemoryRideActivityStore();
    final changes = <RideActivity>[];
    store.changes.listen(changes.add);
    expect(store.current, const RideActivity());
    const fixed = RideActivity(
      recording: true,
      location: RideLocationState.fixed,
    );
    store
      ..update(activity: const RideActivity())
      ..update(activity: fixed)
      ..update(activity: fixed)
      ..update(activity: const RideActivity());
    expect(changes, [fixed, const RideActivity()]);
  });
}
