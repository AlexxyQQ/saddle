import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/firebase/firebase_setup.dart';

void main() {
  const real = FirebaseOptions(
    apiKey: 'AIzaSyExample',
    appId: '1:123456789:ios:abcdef',
    messagingSenderId: '123456789',
    projectId: 'saddle-app',
  );

  test('real options are not placeholders', () {
    expect(FirebaseSetup.isPlaceholder(options: real), isFalse);
  });

  test('template options are placeholders', () {
    expect(
      FirebaseSetup.isPlaceholder(
        options: real.copyWith(appId: 'YOUR_IOS_APP_ID'),
      ),
      isTrue,
    );
    expect(
      FirebaseSetup.isPlaceholder(options: real.copyWith(apiKey: '')),
      isTrue,
    );
  });

  test('initialize skips placeholder config without throwing', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final ready = await FirebaseSetup.initialize(
      options: () => real.copyWith(projectId: 'YOUR_PROJECT_ID'),
    );
    expect(ready, isFalse);
  });

  test('initialize reports failure when options cannot be resolved', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final ready = await FirebaseSetup.initialize(
      options: () => throw UnsupportedError('no options'),
    );
    expect(ready, isFalse);
  });
}
