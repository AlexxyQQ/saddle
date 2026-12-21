import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_navigation_activity.dart';

void main() {
  test('starts idle and reports only real changes', () {
    final activity = InMemoryNavigationActivity();
    final changes = <bool>[];
    activity.changes.listen(changes.add);
    expect(activity.active, isFalse);
    activity
      ..update(active: false)
      ..update(active: true)
      ..update(active: true)
      ..update(active: false);
    expect(changes, [true, false]);
    expect(activity.active, isFalse);
  });
}
