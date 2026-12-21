import 'dart:ui' show AppLifecycleState;

import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/lifecycle/domain/enums/app_lifecycle_status.dart';
import 'package:saddle/core/services/lifecycle/presentation/flutter_app_lifecycle.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late FlutterAppLifecycle lifecycle;

  setUp(() {
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    lifecycle = FlutterAppLifecycle();
  });

  tearDown(() => lifecycle.dispose());

  test('every Flutter state maps to the status of the same name', () {
    for (final state in AppLifecycleState.values) {
      expect(FlutterAppLifecycle.statusOf(state: state).name, state.name);
    }
  });

  test('current follows the binding without a listener', () {
    expect(lifecycle.current, AppLifecycleStatus.resumed);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(lifecycle.current, AppLifecycleStatus.inactive);
  });

  test('changes are delivered as they happen until cancelled', () async {
    final seen = <AppLifecycleStatus>[];
    final changes = lifecycle.changes.listen(seen.add);

    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(seen, [AppLifecycleStatus.inactive]);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await changes.cancel();
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);

    expect(seen, [AppLifecycleStatus.inactive, AppLifecycleStatus.resumed]);
  });
}
