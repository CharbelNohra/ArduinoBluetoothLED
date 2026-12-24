# Arduino Bluetooth LED

Turns an LED on an Arduino Uno on and off over Bluetooth, using an HC-06 module and an Android app. It can also be controlled from a Windows PC with PuTTY.

**Status:** working.

- **Android app:** tested on 2026-12-24 with a Samsung SM-A346E on Android 17, including lost connections, Bluetooth off and a refused permission.
- **PuTTY on Windows:** tested on 2026-12-21 with `1`, `0` and `S`.

**LED pin:** the tested version uses D13. The original plan was an external LED on D8.

The external LED on D13 was confirmed switching on 2026-12-21. D13 also drives the LED built into the Uno, so both switch together.

```
Android app or PuTTY --Bluetooth--> HC-06 --serial--> Arduino Uno --D13--> LED
```

## Open in VS Code

Open this folder, `ArduinoBluetoothLED`, not one of the folders inside it.

```
ArduinoBluetoothLED/          open this in VS Code
├── README.md
├── arduino/
│   └── ArduinoBluetooth/
│       └── ArduinoBluetooth.ino
├── docs/
└── flutter_app/              the Android app
```

Keep the `ArduinoBluetooth` folder and `.ino` file names the same, because the Arduino IDE requires them to match.

## Commands

| Send | Result | Reply over Bluetooth |
|---|---|---|
| `1` | LED on | `LED_ON` |
| `0` | LED off | `LED_OFF` |
| `S` (capital) | LED unchanged, state reported | `LED_ON` or `LED_OFF` |
| Anything else | Ignored | None |

`S` lets an app show the right state when it connects. It uses the same two replies, so an app has only one format to read.

A reply means the Arduino ran the command. It cannot detect whether the LED physically lit.

## Set up the Arduino

1. Wire the circuit as shown in [docs/wiring.md](docs/wiring.md).
2. Open `arduino/ArduinoBluetooth/ArduinoBluetooth.ino` in the Arduino IDE. Choose Arduino Uno and its USB port (COM10 when this was built), then upload.

## Run the Android app

You need Flutter 3.44 or newer and a real Android phone, because the emulator cannot reach the HC-06.

1. In the phone's Bluetooth settings, pair with HC-06. The PIN is 1234.
2. Close PuTTY. The HC-06 accepts one connection at a time.
3. Connect the phone by USB with USB debugging on.
4. In VS Code, open `flutter_app/lib/main.dart`, select the phone as the device and press F5. Or run `flutter run` from inside `flutter_app/`.
5. Allow the Nearby devices permission, tap HC-06, then use On and Off.

Run the automated tests from inside `flutter_app/`. They need no phone or Arduino:

```
flutter test
```

## Use PuTTY instead

1. In Windows Bluetooth settings, pair with HC-06. The PIN is 1234.
2. In More Bluetooth settings, open the COM Ports tab and note the **Outgoing** port named `HC-06 'Dev B'`.
3. In PuTTY, choose Serial, enter that port, set the speed to 9600, and open it. The HC-06 LED changes from blinking to solid.
4. Type `1`, then `0`. PuTTY shows `LED_ON`, then `LED_OFF`. It normally does not show the keys you type.
5. Type capital `S` at any time to see the current state.

If something fails, see [docs/troubleshooting.md](docs/troubleshooting.md).

## How the Arduino code works

- **`SoftwareSerial bluetooth(10, 11)`** creates a second serial port. The order is receive pin, then transmit pin, from the Arduino's side.
- **`setup()`** runs once. It makes D13 an output, turns the LED off so it starts in a known state, and opens both serial links at 9600 baud: USB for debug messages and Bluetooth for commands and replies.
- **`loop()`** runs forever. It reads each waiting character and passes it to `handleCommand()`.
- **`handleCommand()`** decides what a character does. It switches the LED, prints a debug message over USB with `Serial.println()`, and sends the reply over Bluetooth with `bluetooth.println()`. For `S`, it reads the pin with `digitalRead()`, which also works on an output pin, so no separate variable has to be kept in sync. A new command would be a new `case` here, and the code that reads Bluetooth would stay the same.

Commands are characters, not numbers: `'1'` is the character code 49. That is why the code compares with `'1'` and not `1`.

## How the app is built

The app uses MVVM (Model, View, ViewModel) and keeps three layers apart:

| Layer | Files in `flutter_app/lib/` | Job |
|---|---|---|
| Connection | `core/connection/` | Moves bytes. Knows nothing about LEDs |
| Device logic | `features/led/led_device.dart` and the two `_view_model.dart` files | Commands, replies, the 2-second timeout, and the state the screens show |
| Screens | `features/led/*_screen.dart` | Show the state and pass on taps |

Only `bluetooth_device_link.dart` uses the Bluetooth package. The rest of the app uses the `DeviceLink` interface, so a Wi-Fi version could replace it. The tests use a fake one.

## Files

| Path | Contents |
|---|---|
| `arduino/ArduinoBluetooth/ArduinoBluetooth.ino` | The sketch |
| `flutter_app/lib/` | The app |
| `flutter_app/test/` | Its automated tests |
| [docs/project_instructions.md](docs/project_instructions.md) | The project instructions, and what has changed since |
| [docs/flutter_app_plan.md](docs/flutter_app_plan.md) | The plan for the phone app, and its test results |
| [docs/wiring.md](docs/wiring.md) | Connections and the reasons for them |
| [docs/hardware.md](docs/hardware.md) | Parts and HC-06 details |
| [docs/troubleshooting.md](docs/troubleshooting.md) | Problems and checks |
