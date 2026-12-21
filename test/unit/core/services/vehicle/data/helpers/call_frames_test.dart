import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/helpers/call_frames.dart';
import 'package:saddle/core/services/vehicle/data/helpers/frame_ids.dart';

void main() {
  String caller(String value) => CallFrames.callerText(nameOrNumber: value);

  test('strips the country code', () {
    expect(caller('+919876543210'), '9876543210');
    expect(caller('+91 98765 43210'), '9876543210');
  });

  test('numbers are digits only', () {
    expect(caller('(987) 654-3210'), '9876543210');
    final marked = String.fromCharCodes([
      0x202A,
      ...'(987) 654-3210'.codeUnits,
      0x202C,
    ]);
    expect(caller(marked), '9876543210');
  });

  test('names are kept', () {
    expect(caller('Mom'), 'Mom');
    expect(caller(' Ravi Kumar '), 'Ravi Kumar');
  });

  test('caller frame carries the text', () {
    final frame = CallFrames.caller(nameOrNumber: '+919876543210');
    expect(frame[1], FrameIds.caller);
    expect(ascii.decode(frame.sublist(2, 12)), '9876543210');
    expect(frame.last, 0xFF);
  });

  group('label', () {
    String label({String? name, String? number}) => CallFrames.label(
      name: name,
      number: number,
      fallback: CallFrames.unknownCaller,
    );

    test('prefers the contact name', () {
      expect(label(name: 'Mom', number: '+919876543210'), 'Mom');
    });

    test('falls back to the number without the country code', () {
      expect(label(number: '+919876543210'), '9876543210');
      expect(label(name: ' ', number: '98765 43210'), '9876543210');
    });

    test('falls back to the given text', () {
      expect(label(), CallFrames.unknownCaller);
      expect(label(name: '', number: '  '), CallFrames.unknownCaller);
      expect(
        CallFrames.label(
          name: null,
          number: null,
          fallback: CallFrames.outgoingCall,
        ),
        CallFrames.outgoingCall,
      );
    });
  });

  test('rank orders names over numbers over fallbacks', () {
    int rank(String? label) => CallFrames.rank(label: label);
    expect(rank(null), -1);
    expect(rank(CallFrames.unknownCaller), 0);
    expect(rank(CallFrames.outgoingCall), 0);
    expect(rank(''), 0);
    expect(rank('+91 98765 43210'), 1);
    expect(rank('Mom'), 2);
  });

  test('fallback labels fit one display text frame', () {
    for (final text in [CallFrames.unknownCaller, CallFrames.outgoingCall]) {
      final frame = CallFrames.caller(nameOrNumber: text);
      expect(ascii.decode(frame.sublist(2, 2 + text.length)), text);
    }
  });
}
