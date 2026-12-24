# Wiring

Unplug the USB cable before changing any wire. Match wires to the labels printed on the HC-06, not to a pin order from an online picture.

## Connections

| From | To | Why |
|---|---|---|
| HC-06 VCC | Uno 5V | The board is marked for 3.6V-6V power |
| HC-06 GND | Uno GND | Both boards need the same 0V reference to read each other's signals |
| HC-06 TXD | Uno D10 | Data from Bluetooth to the Arduino |
| Uno D11 | 1kΩ, then HC-06 RXD | Data from the Arduino to Bluetooth, through the divider |
| HC-06 RXD | 2kΩ, then GND | The second half of the divider |
| Uno D13 | 220Ω, then LED long leg (anode, +) | Switches the external LED |
| LED short leg (cathode, -) | GND | Completes the circuit |

TX and RX cross over: one side's transmit goes to the other side's receive.

## Voltage divider

```
Uno D11 ---[ 1kΩ ]---+--- HC-06 RXD
                     |
                  [ 2kΩ ]
                     |
                    GND
```

The Uno sends 5V signals, but the HC-06 signal pins are 3.3V. The two resistors share the 5V in proportion to their size, and RXD sees the part across the 2kΩ:

`5V x 2k / (1k + 2k) = 3.33V`

**Never connect D11 straight to RXD.** If the resistors are swapped, RXD gets only about 1.7V, which may be too low to read as a high signal.

TXD needs no divider. Its 3.3V output is safe for the Uno, which reads anything above about 3V as high.

The sketch sends its `LED_ON` and `LED_OFF` replies, including the answer to `S`, through D11 and this divider. This direction was tested on 2026-12-21.

## LED

The tested sketch uses D13, which also drives the small LED built into the Uno. The built-in LED needs no wiring. The external LED on D13 was confirmed working on 2026-12-21. The planned wiring is below, and both LEDs switch together:

```
Uno D13 ---[ 220Ω ]---(long leg) LED (short leg)--- GND
```

An LED conducts in one direction only and does not limit its own current, so the resistor does that. For a typical red LED that drops about 2V, the current is `(5V - 2V) / 220Ω`, or about 14mA. That is under the 20mA recommended for a Uno pin. A 330Ω resistor also works and is slightly dimmer.

## Why these pins

- **D10 and D11:** D0 and D1 are the Uno's hardware serial pins, shared with USB. Using them for Bluetooth would interfere with uploads and debug messages, so `SoftwareSerial` creates a second serial port on D10 and D11.
- **D13:** the pin in the tested version. Its built-in LED makes it easy to test without extra parts, but it also blinks briefly when the Uno resets.
- **D8 (original plan):** a free pin with no built-in LED, so it would control an external LED on its own. To switch, move the resistor wire to D8, set `LED_PIN` to 8 and upload again.
