# Flutter Android LED app plan

Approved by Charbel on 21 December 2026. App code starts when Charbel says so. This is a copy of the [plan document](https://claude.ai/artifact/7Qp1i4hJoRdiKmPpXmXBxJ).

## Scope

Version 1 is an Android app that connects to the paired HC-06, shows whether the LED is on, and switches it. The Arduino sketch and wiring stay as they are.

Not included: Bluetooth scanning inside the app, automatic reconnect, more LEDs, iPhone, web, Wi-Fi and Supabase.

## Screens

1. **Choose device.** Lists the devices already paired with the phone. Tapping HC-06 connects. If the list is empty, a button opens Android's Bluetooth settings, where pairing happens once with PIN 1234 or 0000.
2. **LED control.** Shows the connection status, the LED state, On and Off buttons, Refresh and Disconnect.

| Situation | What the app does |
|---|---|
| Just connected | Sends `S` and shows "Checking" until the reply arrives |
| On or Off tapped | Sends `1` or `0`, disables the buttons, and changes the LED state only when the reply arrives |
| No reply in 2 seconds | Shows "No reply from Arduino" and marks the state unknown |
| Connection lost | Marks the state unknown and offers Reconnect |
| App returns to the foreground | Sends `S` again if still connected |

The app never assumes a command worked. Pressing the Uno's reset button turns the LED off without sending anything, and the Bluetooth link may stay up. Refresh corrects the display in that case.

## Bluetooth library

Use [flutter_classic_bluetooth](https://pub.dev/packages/flutter_classic_bluetooth), pinned to 1.7.7. It supports Bluetooth Classic serial, names the HC-06 in its documentation, and splits incoming bytes into lines. Popular BLE packages cannot talk to an HC-06.

| Package | Latest release | License | Verdict |
|---|---|---|---|
| [flutter_classic_bluetooth](https://pub.dev/packages/flutter_classic_bluetooth) | 1.7.7, 4 Dec 2026 | MIT | **Chosen.** Active, and has permission handling built in |
| [flutter_blue_classic](https://pub.dev/packages/flutter_blue_classic) | 0.1.1, 26 Jun 2026 | GPL-3.0 | Fallback. Its license could oblige a distributed app to be open source |
| [bluetooth_classic](https://pub.dev/packages/bluetooth_classic) | 0.0.4, 12 Jun 2025 | MIT | Early version, slower releases |
| [flutter_bluetooth_serial](https://pub.dev/packages/flutter_bluetooth_serial) | 0.4.0, 17 Aug 2021 | MIT | Common in tutorials, but no release in five years |

The chosen package needs Flutter 3.44 or newer. On 21 December 2026 the stable version was 3.50.3, which [supports Android 7 (API 24) and newer](https://docs.flutter.dev/reference/supported-platforms).

**Main risk:** the package is young and has had many quick releases, including a fix to Android reading in 1.7.7. Pinning the version avoids surprise changes, and keeping it behind one class makes it replaceable. It has not been tried with this HC-06 yet, so that is the first thing to test.

## Android permissions

The user sees one Nearby devices request on Android 12 or newer, and none on Android 7 to 11. The package adds the manifest entries itself.

| Phone | Permission the app asks for | What the user sees |
|---|---|---|
| Android 12 or newer | `BLUETOOTH_CONNECT` and `BLUETOOTH_SCAN` | Nearby devices prompt |
| Android 7 to 11 | None while running | Nothing |

[Android's rules](https://developer.android.com/develop/connectivity/bluetooth/bt-permissions) require only `BLUETOOTH_CONNECT` to talk to a paired device. The plan also requests `BLUETOOTH_SCAN` because the package cancels any running scan before it connects. From reading its source, connecting without that permission is likely to fail. Step 2 below checks this on the phone.

On Android 7 to 11, asking the package for scan permission would trigger a location prompt. The app will therefore skip that request on those versions.

If permission is refused, the app explains why it is needed and links to the phone's app settings.

## Code structure

The app lives in its own folder beside `arduino/`, and only one file knows about the Bluetooth package.

```
ArduinoBluetoothLED/
├── arduino/                      unchanged
├── docs/
└── flutter_app/
    ├── lib/
    │   ├── main.dart
    │   ├── bluetooth/device_link.dart    connect, send, receive lines
    │   ├── led/led_controller.dart       commands, replies, timeout, state
    │   └── screens/                      choose device, LED control
    └── test/led_controller_test.dart
```

- **`device_link.dart`** wraps the package. A Wi-Fi version could later replace it without touching the screens.
- **`led_controller.dart`** holds the protocol. It uses Flutter's built-in `ChangeNotifier`, so no state management package is needed.
- **Sending:** one character at a time, with no line ending. One command waits for its reply before the next is sent.
- **Receiving:** Bluetooth can deliver `LED_ON` in pieces, such as `LED` then `_ON`. The app joins bytes until the line ends, then accepts only `LED_ON` or `LED_OFF` and ignores anything else.

The 9600 baud setting does not appear in the app. It applies only to the wire between the HC-06 and the Uno.

## Build and test steps

Each step ends with a check by Charbel before the next one starts. A real Android phone is required, because the emulator cannot reach the HC-06.

1. **Set up.** Install or update Flutter, then run the empty starter app on the phone.
   - Pass: `flutter doctor` shows no Android problems and the app opens.
2. **Prove the connection.** Pair the HC-06 in Android settings. Build a bare test screen that connects, sends `S` and prints the reply.
   - Pass: `LED_ON` or `LED_OFF` appears, matching the LED.
   - If it fails because of the package, switch to the fallback here, before any real screens exist.
3. **Control logic.** Write `led_controller.dart` with automated tests that use a fake connection.
   - Pass: tests cover split replies, unknown text, no reply and a lost connection.
4. **Screens.** Build both screens and connect them to the logic.
   - Pass: On and Off switch the LED, and the display matches it.
5. **Failure checks on the phone.** Try each of these:
   - Refuse the permission, then allow it.
   - Turn the phone's Bluetooth off.
   - Unplug the Uno while connected, then plug it in and reconnect.
   - Turn the LED on, disconnect, reconnect, and confirm the app shows On.
   - Press the Uno's reset button, then Refresh.
6. **Document.** Update the README and troubleshooting notes with the tested result.

Close PuTTY before testing with the phone. The HC-06 handles one connection at a time, so the phone cannot connect while the PC holds it.

## Open questions

- [ ] Which Android version does the phone run? It decides which permission path gets tested.
- [ ] Is Flutter installed on the PC, and which version? `flutter --version` shows it. It must be 3.44 or newer.
