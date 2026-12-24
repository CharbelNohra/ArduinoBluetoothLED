# Arduino Bluetooth LED

Turns an LED on an Arduino Uno on and off over Bluetooth, using an HC-06 module and a Windows PC.

**Status:** tested on 2026-12-21. From PuTTY over Bluetooth, `1` turned the LED on and `0` turned it off, and the replies `LED_ON` and `LED_OFF` appeared in PuTTY. The `S` status command was tested the same day.

**LED pin:** the tested version uses D13. The original plan was an external LED on D8.

The external LED on D13 was confirmed switching on 2026-12-21. D13 also drives the LED built into the Uno, so both switch together.

```
PuTTY on Windows --Bluetooth--> HC-06 --serial--> Arduino Uno --D13--> LED
```

## Open in VS Code

Open this folder, `ArduinoBluetoothLED`, not one of the folders inside it. Create the Flutter project here with the name `flutter_app`:

```
flutter create --platforms=android flutter_app
```

Run that in the VS Code terminal. It makes a new `flutter_app/` folder beside `arduino/` and `docs/`. Run later Flutter commands from inside `flutter_app/`. The approved plan is in [docs/flutter_app_plan.md](docs/flutter_app_plan.md).

```
ArduinoBluetoothLED/          open this in VS Code
├── README.md
├── arduino/
│   └── ArduinoBluetooth/
│       └── ArduinoBluetooth.ino
├── docs/
└── flutter_app/              created by the command above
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

## Run it

1. Wire the circuit as shown in [docs/wiring.md](docs/wiring.md).
2. Open `arduino/ArduinoBluetooth/ArduinoBluetooth.ino` in the Arduino IDE. Choose Arduino Uno and its USB port (COM10 when this was built), then upload.
3. In Windows Bluetooth settings, pair with HC-06. The PIN is usually 1234 or 0000.
4. In More Bluetooth settings, open the COM Ports tab and note the **Outgoing** port named `HC-06 'Dev B'`.
5. In PuTTY, choose Serial, enter that port, set the speed to 9600, and open it. The HC-06 LED changes from blinking to solid.
6. Type `1`, then `0`. PuTTY shows `LED_ON`, then `LED_OFF`. It normally does not show the keys you type.
7. Type capital `S` at any time to see the current state.

If something fails, see [docs/troubleshooting.md](docs/troubleshooting.md).

## How the code works

- **`SoftwareSerial bluetooth(10, 11)`** creates a second serial port. The order is receive pin, then transmit pin, from the Arduino's side.
- **`setup()`** runs once. It makes D13 an output, turns the LED off so it starts in a known state, and opens both serial links at 9600 baud: USB for debug messages and Bluetooth for commands and replies.
- **`loop()`** runs forever. It reads each waiting character and passes it to `handleCommand()`.
- **`handleCommand()`** decides what a character does. It switches the LED, prints a debug message over USB with `Serial.println()`, and sends the reply over Bluetooth with `bluetooth.println()`. For `S`, it reads the pin with `digitalRead()`, which also works on an output pin, so no separate variable has to be kept in sync. A new command would be a new `case` here, and the code that reads Bluetooth would stay the same.

Commands are characters, not numbers: `'1'` is the character code 49. That is why the code compares with `'1'` and not `1`.

## Files

| Path | Contents |
|---|---|
| `arduino/ArduinoBluetooth/ArduinoBluetooth.ino` | The sketch |
| [docs/project_instructions.md](docs/project_instructions.md) | The project instructions, and what has changed since |
| [docs/flutter_app_plan.md](docs/flutter_app_plan.md) | The approved plan for the phone app |
| [docs/wiring.md](docs/wiring.md) | Connections and the reasons for them |
| [docs/hardware.md](docs/hardware.md) | Parts and HC-06 details |
| [docs/troubleshooting.md](docs/troubleshooting.md) | Problems and checks |
