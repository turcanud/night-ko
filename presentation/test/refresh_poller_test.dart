import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:presentation/core/refresh/refresh_poller.dart';

void main() {
  test('does not overlap refreshes and cancellation stops future timers', () {
    fakeAsync((async) {
      var calls = 0;
      var completer = Completer<void>();
      final poller = RefreshPoller(() {
        calls++;
        return completer.future;
      });
      poller.start(hasActiveAlerts: true);
      async.elapse(const Duration(seconds: 60));
      expect(calls, 1);

      async.elapse(const Duration(minutes: 10));
      expect(calls, 1);
      completer.complete();
      async.flushMicrotasks();
      completer = Completer<void>();
      async.elapse(const Duration(seconds: 60));
      expect(calls, 2);

      async.elapse(const Duration(minutes: 5));
      poller.dispose();
      completer.complete();
      async.flushMicrotasks();
      async.elapse(const Duration(hours: 1));
      expect(calls, 2);
    });
  });

  test('uses five-minute idle polling and exponential failure backoff', () {
    fakeAsync((async) {
      var calls = 0;
      final poller = RefreshPoller(() async {
        calls++;
        if (calls < 3) throw StateError('offline');
      });
      poller.start(hasActiveAlerts: false);
      async.elapse(const Duration(minutes: 4, seconds: 59));
      expect(calls, 0);
      async.elapse(const Duration(seconds: 1));
      async.flushMicrotasks();
      expect(calls, 1);
      async.elapse(const Duration(minutes: 5));
      async.flushMicrotasks();
      expect(calls, 2);
      async.elapse(const Duration(minutes: 9, seconds: 59));
      expect(calls, 2);
      async.elapse(const Duration(seconds: 1));
      async.flushMicrotasks();
      expect(calls, 3);
      poller.dispose();
    });
  });
}
