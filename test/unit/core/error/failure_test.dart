import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/config/constants/gen/locale_keys.g.dart';
import 'package:saddle/core/error/failure.dart';

void main() {
  test('unknown failure uses the generic localization key', () {
    expect(
      const Failure.unknown().messageKey,
      LocaleKeys.common_errors_somethingWentWrong,
    );
    expect(
      Failure.unknownMessageKey,
      LocaleKeys.common_errors_somethingWentWrong,
    );
  });

  test('validation failure carries a key and is typed validation', () {
    const failure = Failure.validation(messageKey: 'features.care.fillInvalid');

    expect(failure.type, FailureType.validation);
    expect(failure.messageKey, 'features.care.fillInvalid');
    expect(failure.serverMessage, isNull);
  });

  test('serverMessage takes part in equality', () {
    const a = Failure(messageKey: 'k', serverMessage: 'one');
    const b = Failure(messageKey: 'k', serverMessage: 'two');

    expect(a, isNot(b));
    expect(a, const Failure(messageKey: 'k', serverMessage: 'one'));
  });
}
