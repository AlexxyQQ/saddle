import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/presentation/design/motion/motion.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <String>[];

  setUp(() {
    calls.clear();
    Haptics.enabled.value = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            calls.add(call.arguments as String);
          }
          return null;
        });
  });

  tearDown(() {
    Haptics.enabled.value = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  test('maps single haptics', () async {
    await Haptics.play(SaddleHaptic.selection);
    await Haptics.play(SaddleHaptic.light);
    await Haptics.play(SaddleHaptic.medium);
    await Haptics.play(SaddleHaptic.heavy);
    expect(calls, [
      'HapticFeedbackType.selectionClick',
      'HapticFeedbackType.lightImpact',
      'HapticFeedbackType.mediumImpact',
      'HapticFeedbackType.heavyImpact',
    ]);
  });

  test('success is light then medium', () async {
    await Haptics.play(SaddleHaptic.success);
    expect(calls, [
      'HapticFeedbackType.lightImpact',
      'HapticFeedbackType.mediumImpact',
    ]);
  });

  test('error is a heavy double', () async {
    await Haptics.play(SaddleHaptic.error);
    expect(calls, [
      'HapticFeedbackType.heavyImpact',
      'HapticFeedbackType.heavyImpact',
    ]);
  });

  test('disabled flag silences everything', () async {
    Haptics.enabled.value = false;
    await Haptics.play(SaddleHaptic.heavy);
    expect(calls, isEmpty);
  });
}
