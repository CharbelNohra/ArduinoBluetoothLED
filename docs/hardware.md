# Hardware

## Parts

- Arduino Uno and USB cable
- HC-06 Bluetooth module on a 4-pin breakout board
- LED with a 220Ω resistor (330Ω also works)
- 1kΩ and 2kΩ resistors for the voltage divider
- Breadboard and jumper wires

## HC-06 board

Read from the markings on this board:

| Item | Value |
|---|---|
| Pins fitted | VCC, GND, TXD, RXD |
| Printed but no pin fitted | STATE, EN |
| Power | 3.6V-6V |
| Signal level | 3.3V |

**Power and signal voltage are different things.** The 3.6V-6V range applies only to VCC, so 5V is fine there. TXD and RXD work at 3.3V, which is why RXD needs the [voltage divider](wiring.md#voltage-divider).

The HC-06 uses Bluetooth Classic and appears to Windows as a serial (COM) port. The sketch talks to it at 9600 baud, its usual factory setting, and that worked.

The pairing PIN is **1234**. On the PC used to build this, the outgoing Bluetooth port is COM11.

## Not recorded yet

- [ ] Left-to-right order of the four HC-06 pins: ____
