import 'package:arduino_led/core/connection/device_link.dart';
import 'package:arduino_led/features/led/led_device.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes/fake_device_link.dart';

void main() {
  late FakeConnection connection;
  late List<LedState> reports;

  /// Runs [body] with a clock the test controls.
  void withDevice(void Function(FakeAsync async, LedDevice device) body) {
    fakeAsync((async) {
      connection = FakeConnection();
      reports = [];
      final device = LedDevice(connection);
      device.reports.listen(reports.add);
      body(async, device);
    });
  }

  /// Tracks how a command ends: null while waiting, then 'done' or the error.
  Object? Function() outcomeOf(Future<void> command) {
    Object? outcome;
    command.then<void>(
      (_) => outcome = 'done',
      onError: (Object e) {
        outcome = e;
      },
    );
    return () => outcome;
  }

  final isConnectionLost = isA<LinkException>().having(
    (e) => e.failure,
    'failure',
    LinkFailure.connectionLost,
  );

  test('sends single characters with no line ending', () {
    withDevice((async, device) {
      device.turnOn();
      async.flushMicrotasks();
      connection.receive('LED_ON\r\n');
      async.flushMicrotasks();
      device.turnOff();
      async.flushMicrotasks();
      connection.receive('LED_OFF\r\n');
      async.flushMicrotasks();
      device.requestState();
      async.flushMicrotasks();
      connection.receive('LED_OFF\r\n');
      async.flushMicrotasks();

      expect(connection.sent, ['1', '0', 'S']);
      expect(reports, [LedState.on, LedState.off, LedState.off]);
    });
  });

  test('joins a reply that arrives in pieces', () {
    withDevice((async, device) {
      final outcome = outcomeOf(device.turnOn());
      for (final piece in ['LED', '_ON', '\r']) {
        expect(outcome(), isNull);
        connection.receive(piece);
        async.flushMicrotasks();
      }
      connection.receive('\n');
      async.flushMicrotasks();

      expect(outcome(), 'done');
      expect(reports, [LedState.on]);
    });
  });

  test('reads two replies that arrive together', () {
    withDevice((async, device) {
      connection.receive('LED_ON\r\nLED_OFF\r\n');
      async.flushMicrotasks();
      expect(reports, [LedState.on, LedState.off]);
    });
  });

  test('ignores unknown text and keeps waiting', () {
    withDevice((async, device) {
      final outcome = outcomeOf(device.requestState());
      connection.receive('hello\r\nled_on\r\nLED_ONX\r\n\r\n\xff\xfe\r\n');
      async.flushMicrotasks();
      expect(outcome(), isNull);
      expect(reports, isEmpty);

      connection.receive('LED_OFF\r\n');
      async.flushMicrotasks();
      expect(outcome(), 'done');
    });
  });

  test('gives up after exactly 2 seconds without a reply', () {
    withDevice((async, device) {
      final outcome = outcomeOf(device.requestState());
      async.elapse(const Duration(milliseconds: 1999));
      expect(outcome(), isNull);
      async.elapse(const Duration(milliseconds: 1));
      expect(outcome(), isA<NoReplyException>());
    });
  });

  test('a late reply does not complete the next command', () {
    withDevice((async, device) {
      outcomeOf(device.turnOn());
      async.elapse(LedDevice.replyTimeout);

      final turnOff = outcomeOf(device.turnOff());
      connection.receive('LED_ON\r\n');
      async.flushMicrotasks();
      expect(turnOff(), isNull);

      connection.receive('LED_OFF\r\n');
      async.flushMicrotasks();
      expect(turnOff(), 'done');
      expect(reports.last, LedState.off);
    });
  });

  test('refuses a second command while one is waiting', () {
    withDevice((async, device) {
      outcomeOf(device.turnOn());
      final second = outcomeOf(device.turnOff());
      async.flushMicrotasks();
      expect(second(), isA<StateError>());
      expect(connection.sent, ['1']);
    });
  });

  test('a lost connection fails the waiting command at once', () {
    withDevice((async, device) {
      final waiting = outcomeOf(device.turnOn());
      async.flushMicrotasks();
      connection.drop();
      async.flushMicrotasks();
      expect(waiting(), isConnectionLost);

      final next = outcomeOf(device.turnOn());
      async.flushMicrotasks();
      expect(next(), isConnectionLost);
      expect(connection.sent, ['1']);
    });
  });
}
