import 'package:arduino_led/core/connection/device_link.dart';
import 'package:arduino_led/features/led/led_device.dart';
import 'package:arduino_led/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../fakes/fake_device_link.dart';

void main() {
  late FakeDeviceLink link;
  setUp(() => link = FakeDeviceLink());

  Future<void> openApp(WidgetTester tester) async {
    await tester.pumpWidget(ArduinoLedApp(link: link));
    await tester.pumpAndSettle();
  }

  Future<void> reply(WidgetTester tester, String line) async {
    link.connections.last.receive('$line\r\n');
    await tester.pumpAndSettle();
  }

  /// Opens the LED screen and answers its first status request.
  Future<void> openLed(WidgetTester tester) async {
    await openApp(tester);
    await tester.tap(find.text('HC-06'));
    await tester.pumpAndSettle();
    expect(find.text('Checking'), findsOneWidget);
    await reply(tester, 'LED_OFF');
  }

  Future<void> leaveAndReturn(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  bool isEnabled(WidgetTester tester, String label) => tester
      .widget<FilledButton>(find.widgetWithText(FilledButton, label))
      .enabled;

  testWidgets('On switches the LED and waits for the reply', (tester) async {
    await openLed(tester);
    expect(find.text('LED is off'), findsOneWidget);

    await tester.tap(find.text('On'));
    await tester.pump();
    expect(link.connections.last.sent, ['S', '1']);
    expect(find.text('LED is off'), findsOneWidget);
    expect(isEnabled(tester, 'On'), isFalse);
    expect(isEnabled(tester, 'Off'), isFalse);

    await reply(tester, 'LED_ON');
    expect(find.text('LED is on'), findsOneWidget);
    expect(isEnabled(tester, 'Off'), isTrue);
  });

  testWidgets('shows when the Arduino does not reply', (tester) async {
    await openLed(tester);
    await tester.tap(find.text('On'));
    await tester.pump(LedDevice.replyTimeout);
    expect(find.text('No reply from Arduino'), findsOneWidget);
    expect(find.text('LED state unknown'), findsOneWidget);
  });

  testWidgets('offers Reconnect after losing the connection', (tester) async {
    await openLed(tester);
    link.connections.last.drop();
    await tester.pumpAndSettle();
    expect(find.text('The connection was lost.'), findsOneWidget);

    await tester.tap(find.text('Reconnect'));
    await tester.pumpAndSettle();
    await reply(tester, 'LED_ON');
    expect(find.text('LED is on'), findsOneWidget);
  });

  testWidgets('asks for the state again on returning to the app', (
    tester,
  ) async {
    await openLed(tester);
    await leaveAndReturn(tester);
    expect(link.connections.last.sent, ['S', 'S']);
    await reply(tester, 'LED_ON');
    expect(find.text('LED is on'), findsOneWidget);
  });

  testWidgets('going back closes the connection', (tester) async {
    await openLed(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(link.connections.last.isClosed, isTrue);
    expect(find.text('Choose device'), findsOneWidget);
  });

  testWidgets('with nothing paired, offers settings and reloads on return', (
    tester,
  ) async {
    link.devices = [];
    await openApp(tester);
    expect(find.textContaining('No paired devices'), findsOneWidget);

    await tester.tap(find.text('Open Bluetooth settings'));
    expect(link.openedSettings, [LinkSettings.devices]);
    link.devices = [testDevice];
    await leaveAndReturn(tester);
    expect(find.text('HC-06'), findsOneWidget);
  });

  testWidgets('a refused permission is not asked again by itself', (
    tester,
  ) async {
    link.listFailure = LinkFailure.permissionDenied;
    await openApp(tester);
    expect(find.textContaining('Nearby devices permission'), findsOneWidget);
    // Closing the system prompt also returns to the app.
    await leaveAndReturn(tester);
    expect(link.listCalls, 1);

    link.listFailure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('HC-06'), findsOneWidget);
  });

  testWidgets('a blocked permission leads to the app settings', (tester) async {
    link.listFailure = LinkFailure.permissionBlocked;
    await openApp(tester);
    await tester.tap(find.text('Open app settings'));
    expect(link.openedSettings, [LinkSettings.app]);
  });

  testWidgets('explains that Bluetooth is off', (tester) async {
    link.listFailure = LinkFailure.radioOff;
    await openApp(tester);
    expect(find.textContaining('Bluetooth is off'), findsOneWidget);
    await tester.tap(find.text('Open Bluetooth settings'));
    expect(link.openedSettings, [LinkSettings.devices]);
  });
}
