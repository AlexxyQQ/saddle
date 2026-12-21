import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/ride_assist/data/helpers/call_notice.dart';

void main() {
  test('the call style type decides', () {
    expect(
      CallNotice.isRinging(callType: 1, fullScreen: false, flags: 0),
      isTrue,
    );
    expect(
      CallNotice.isRinging(callType: 2, fullScreen: true, flags: 0),
      isFalse,
    );
    expect(
      CallNotice.isRinging(callType: 3, fullScreen: false, flags: 0),
      isFalse,
    );
  });

  test('a plain notification rings only with a full screen intent', () {
    expect(
      CallNotice.isRinging(callType: -1, fullScreen: true, flags: 0),
      isTrue,
    );
    expect(
      CallNotice.isRinging(callType: 0, fullScreen: false, flags: 0x4000),
      isTrue,
    );
    expect(
      CallNotice.isRinging(callType: -1, fullScreen: false, flags: 0),
      isFalse,
    );
  });

  test('caller name prefers title, then person, then text', () {
    expect(
      CallNotice.callerName(title: 'Mom', person: 'Dad', text: 'x'),
      'Mom',
    );
    expect(CallNotice.callerName(title: ' ', person: 'Dad', text: 'x'), 'Dad');
    expect(CallNotice.callerName(title: null, person: null, text: 'x'), 'x');
    expect(CallNotice.callerName(title: null, person: '', text: null), isNull);
  });
}
