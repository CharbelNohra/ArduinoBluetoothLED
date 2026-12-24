# Flutter Android LED app plan

**Status:** version 1 was built and tested on 24 December 2026. See [Results](#results).

Approved by Charbel on 21 December 2026 and started on 24 December 2026. This began as a copy of the [plan document](https://claude.ai/artifact/7Qp1i4hJoRdiKmPpXmXBxJ).

## Scope

Version 1 is an Android app that connects to the paired HC-06, shows whether the LED is on, and switches it. The Arduino sketch and wiring stay as they are.

Not included: Bluetooth scanning inside the app, automatic reconnect, more LEDs, iPhone, web, Wi-Fi and Supabase.

## Screens

1. **Choose device.** Lists the devices already paired with the phone. Tapping HC-06 connects. If the list is empty, a button opens Android's Bluetooth settings, where pairing happens once with PIN 1234.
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

**Main risk:** the package is young and has had many quick releases, including a fix to Android reading in 1.7.7. Pinning the version avoids surprise changes, and keeping it behind one class makes it replaceable. It works with this HC-06, tested on 24 December 2026.

## Android permissions

The user sees one Nearby devices request on Android 12 or newer, and none on Android 7 to 11. The package adds the manifest entries itself.

| Phone | Permission the app asks for | What the user sees |
|---|---|---|
| Android 12 or newer | `BLUETOOTH_CONNECT` and `BLUETOOTH_SCAN` | Nearby devices prompt |
| Android 7 to 11 | None while running | Nothing |

[Android's rules](https://developer.android.com/develop/connectivity/bluetooth/bt-permissions) require only `BLUETOOTH_CONNECT` to talk to a paired device. The plan also requests `BLUETOOTH_SCAN` because the package cancels any running scan before it connects. From reading its source, connecting without that permission is likely to fail. The app therefore requests both.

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
    │   ├── main.dart                         chooses the connection type
    │   ├── core/connection/
    │   │   ├── device_link.dart              interface: list, connect, send, receive
    │   │   └── bluetooth_device_link.dart    the only file using the package
    │   └── features/led/
    │       ├── led_device.dart               commands, replies, timeout
    │       ├── led_view_model.dart           state for the LED screen
    │       ├── led_screen.dart
    │       ├── device_list_view_model.dart   state for the device list
    │       ├── device_list_screen.dart
    │       └── link_failure_message.dart     problem messages for both screens
    └── test/                                 tests and the fake connection
```

- **MVVM by feature:** Charbel chose this on 24 December 2026, because more LEDs, rooms and sensors may follow. It replaced the single `led_controller.dart` in the first plan.
- **`device_link.dart`** is what the rest of the app uses. A Wi-Fi version could later replace the Bluetooth one without touching the screens.
- **`led_device.dart`** holds the protocol. The view models use Flutter's built-in `ChangeNotifier`, so no state management package is needed.
- **`MainActivity.kt`** opens Android's Bluetooth settings, because the package cannot.
- **Sending:** one character at a time, with no line ending. One command waits for its reply before the next is sent.
- **Receiving:** Bluetooth can deliver `LED_ON` in pieces, such as `LED` then `_ON`. The app joins bytes until the line ends, then accepts only `LED_ON` or `LED_OFF` and ignores anything else.
- **Late replies:** replies do not say which command they answer. One that arrives after its timeout never completes a later command that expects the other state, but it still updates the display.

The 9600 baud setting does not appear in the app. It applies only to the wire between the HC-06 and the Uno.

## Build and test steps

Each step ends with a check by Charbel before the next one starts. A real Android phone is required, because the emulator cannot reach the HC-06.

1. **Set up.** Install or update Flutter, then run the empty starter app on the phone.
   - Pass: `flutter doctor` shows no Android problems and the app opens.
2. **Prove the connection.** Pair the HC-06 in Android settings. Build a bare test screen that connects, sends `S` and prints the reply.
   - Pass: `LED_ON` or `LED_OFF` appears, matching the LED.
   - If it fails because of the package, switch to the fallback here, before any real screens exist.
3. **Control logic.** Write `led_device.dart` and `led_view_model.dart` with automated tests that use a fake connection.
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

## Results

Tested on 24 December 2026 with a Samsung SM-A346E on Android 17 and Flutter 3.50.3.

| Step | Result |
|---|---|
| 1. Set up | Passed |
| 2. Prove the connection | Passed. No need for the fallback package |
| 3. Control logic | Passed |
| 4. Screens | Passed, after uploading the project's sketch to the Uno again |
| 5. Failure checks | All five passed |
| 6. Document | Done |

The project has 32 automated tests.

**Not tested:** Android 7 to 11, which uses a different permission path.
