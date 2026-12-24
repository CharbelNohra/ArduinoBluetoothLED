import 'dart:async';

import 'package:arduino_led/core/connection/device_link.dart';
import 'package:arduino_led/features/led/led_device.dart';
import 'package:arduino_led/features/led/led_view_model.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes/fake_device_link.dart';

void main() {
  late FakeDeviceLink link;
  late LedViewModel viewModel;

  setUp(() {
    link = FakeDeviceLink();
    viewModel = LedViewModel(link: link, target: testDevice);
  });

  FakeConnection connection() => link.connections.last;

  void reply(FakeAsync async, String line) {
    connection().receive('$line\r\n');
    async.flushMicrotasks();
  }

  /// Connects and answers the first status request.
  void connect(FakeAsync async, {String state = 'LED_OFF'}) {
    viewModel.connect();
    async.flushMicrotasks();
    reply(async, state);
  }

  void expectDisconnected({required LinkFailure? failure}) {
    expect(viewModel.status, ConnectionStatus.disconnected);
    expect(viewModel.failure, failure);
    expect(viewModel.led, isNull);
    expect(viewModel.isWaiting, isFalse);
    expect(viewModel.canSend, isFalse);
  }

  test('asks for the state on connecting and shows it when it arrives', () {
    fakeAsync((async) {
      viewModel.connect();
      expect(viewModel.status, ConnectionStatus.connecting);
      async.flushMicrotasks();

      expect(viewModel.status, ConnectionStatus.connected);
      expect(connection().sent, ['S']);
      expect(viewModel.led, isNull);
      expect(viewModel.isWaiting, isTrue);

      reply(async, 'LED_ON');
      expect(viewModel.led, LedState.on);
      expect(viewModel.canSend, isTrue);
    });
  });

  test('changes the LED state only when the reply arrives', () {
    fakeAsync((async) {
      connect(async);
      viewModel.turnOn();
      async.flushMicrotasks();
      expect(viewModel.led, LedState.off);
      expect(viewModel.canSend, isFalse);

      reply(async, 'LED_ON');
      expect(viewModel.led, LedState.on);
      expect(viewModel.canSend, isTrue);
    });
  });

  test('ignores taps while a command is waiting', () {
    fakeAsync((async) {
      connect(async);
      viewModel.turnOn();
      viewModel.turnOff();
      viewModel.refresh();
      async.flushMicrotasks();
      expect(connection().sent, ['S', '1']);
    });
  });

  test('no reply makes the state unknown, and refresh recovers', () {
    fakeAsync((async) {
      connect(async);
      viewModel.turnOn();
      async.elapse(LedDevice.replyTimeout);
      expect(viewModel.noReply, isTrue);
      expect(viewModel.led, isNull);
      expect(viewModel.status, ConnectionStatus.connected);
      expect(viewModel.canSend, isTrue);

      viewModel.refresh();
      async.flushMicrotasks();
      expect(viewModel.noReply, isFalse);
      reply(async, 'LED_ON');
      expect(viewModel.led, LedState.on);
    });
  });

  test('a late reply still corrects the display', () {
    fakeAsync((async) {
      connect(async);
      viewModel.turnOn();
      async.elapse(LedDevice.replyTimeout);
      reply(async, 'LED_ON');
      expect(viewModel.led, LedState.on);
      expect(viewModel.noReply, isFalse);
    });
  });

  test('a lost connection makes the state unknown, and can reconnect', () {
    fakeAsync((async) {
      connect(async, state: 'LED_ON');
      connection().drop();
      async.flushMicrotasks();
      expectDisconnected(failure: LinkFailure.connectionLost);
      expect(connection().isClosed, isTrue);

      connect(async, state: 'LED_ON');
      expect(link.connections, hasLength(2));
      expect(viewModel.failure, isNull);
      expect(viewModel.led, LedState.on);
    });
  });

  test('a connection lost while waiting is not reported as no reply', () {
    fakeAsync((async) {
      connect(async);
      viewModel.turnOn();
      async.flushMicrotasks();
      connection().drop();
      async.elapse(LedDevice.replyTimeout);
      expectDisconnected(failure: LinkFailure.connectionLost);
      expect(viewModel.noReply, isFalse);
    });
  });

  test('a failed send counts as a lost connection', () {
    fakeAsync((async) {
      connect(async);
      connection().failSends = true;
      viewModel.turnOn();
      async.flushMicrotasks();
      expectDisconnected(failure: LinkFailure.connectionLost);
      expect(connection().isClosed, isTrue);
    });
  });

  for (final failure in [
    LinkFailure.permissionDenied,
    LinkFailure.permissionBlocked,
    LinkFailure.radioOff,
    LinkFailure.unreachable,
  ]) {
    test('reports ${failure.name} and allows another try', () {
      fakeAsync((async) {
        link.connectFailure = failure;
        viewModel.connect();
        async.flushMicrotasks();
        expectDisconnected(failure: failure);

        link.connectFailure = null;
        connect(async);
        expect(viewModel.failure, isNull);
        expect(viewModel.led, LedState.off);
      });
    });
  }

  test('disconnecting while waiting is not shown as an error', () {
    fakeAsync((async) {
      connect(async);
      viewModel.turnOn();
      async.flushMicrotasks();
      viewModel.disconnect();
      async.elapse(LedDevice.replyTimeout);
      expectDisconnected(failure: null);
      expect(viewModel.noReply, isFalse);
      expect(connection().isClosed, isTrue);
    });
  });

  test('closes a connection that opens after the screen is gone', () {
    fakeAsync((async) {
      final gate = link.connectGate = Completer<void>();
      viewModel.connect();
      viewModel.dispose();
      gate.complete();
      async.flushMicrotasks();
      expect(connection().isClosed, isTrue);
      expect(connection().sent, isEmpty);
    });
  });

  test('leaving the screen closes the connection', () {
    fakeAsync((async) {
      connect(async);
      viewModel.turnOn();
      viewModel.dispose();
      async.elapse(LedDevice.replyTimeout);
      expect(connection().isClosed, isTrue);
    });
  });
}
