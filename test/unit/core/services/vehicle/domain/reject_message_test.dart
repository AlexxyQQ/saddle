import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/reject_message.dart';

void main() {
  test('blank falls back to the default', () {
    expect(RejectMessage.text(custom: '   '), RejectMessage.fallback);
  });

  test('custom text is trimmed and capped', () {
    expect(RejectMessage.text(custom: '  On the scooter '), 'On the scooter');
    expect(RejectMessage.text(custom: 'x' * 200), hasLength(RejectMessage.max));
  });
}
