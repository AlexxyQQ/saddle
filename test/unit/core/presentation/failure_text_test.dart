import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/presentation/failure_text.dart';

void main() {
  test('displayText shows the server message verbatim', () {
    const failure = Failure(
      messageKey: 'common.errors.network.case400',
      serverMessage: 'Title.is taken',
    );

    expect(failure.displayText, 'Title.is taken');
  });

  test('displayText falls back to the (translated) message key', () {
    const failure = Failure(messageKey: 'common.errors.network.case400');

    expect(failure.displayText, 'common.errors.network.case400');
  });

  test('displayText trims the server message', () {
    const failure = Failure(
      messageKey: 'common.errors.network.case400',
      serverMessage: '  Title is taken \n',
    );

    expect(failure.displayText, 'Title is taken');
  });

  test('displayText falls back to the key for a blank server message', () {
    const failure = Failure(
      messageKey: 'common.errors.network.case400',
      serverMessage: '   ',
    );

    expect(failure.displayText, 'common.errors.network.case400');
  });

  test('displayText caps a long server message at 200 characters', () {
    final failure = Failure(
      messageKey: 'common.errors.network.case400',
      serverMessage: 'a' * 500,
    );

    expect(failure.displayText, '${'a' * 200}…');
  });
}
