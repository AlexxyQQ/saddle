import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/navigation/data/helpers/request_pacer.dart';

void main() {
  test('requests are at least a gap apart', () {
    fakeAsync((async) {
      final pacer = RequestPacer(
        gap: const Duration(seconds: 1),
        clock: () => DateTime(2026).add(async.elapsed),
      );
      final at = <int>[];
      for (var i = 0; i < 3; i++) {
        unawaited(
          pacer.pace().then((_) => at.add(async.elapsed.inMilliseconds)),
        );
      }
      async.elapse(const Duration(seconds: 5));
      expect(at, [0, 1000, 2000]);
    });
  });

  test('a request after a quiet spell goes straight away', () {
    fakeAsync((async) {
      final pacer = RequestPacer(
        gap: const Duration(seconds: 1),
        clock: () => DateTime(2026).add(async.elapsed),
      );
      unawaited(pacer.pace());
      async.elapse(const Duration(seconds: 10));
      var done = false;
      unawaited(pacer.pace().then((_) => done = true));
      async.flushMicrotasks();
      expect(done, isTrue);
    });
  });
}
