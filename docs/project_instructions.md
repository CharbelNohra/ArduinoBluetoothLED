# Project instructions

These are Charbel's instructions for this project. Part 1 lists what has changed since they were written. Part 2 is the original text from 20 December 2026, with the sections put in number order and diagrams and code placed in code blocks.

## Part 1: Current rules and changes

### Standing rules

- Ask about anything that is not clear. Do not take any action before Charbel says so.
- Reason carefully and make best-practice decisions.

### What has changed since the original text

Where the two differ, this table is the current state.

| Original | Now |
|---|---|
| LED on D8, not D13 | The tested version uses **D13** |
| Sketch in `arduino/bluetooth_led/bluetooth_led.ino` | `arduino/ArduinoBluetooth/ArduinoBluetooth.ino` |
| `LED_ON` and `LED_OFF` replies come later | Added and tested on 21 December 2026 |
| `S` status command not implemented yet | Added and tested on 21 December 2026 |
| HC-06 power and signal voltage to be verified | Board is marked 3.6V-6V power, 3.3V signal level |
| Do not introduce Flutter yet | The [Flutter plan](flutter_app_plan.md) was approved on 21 December 2026, and Charbel gave the go-ahead on 24 December 2026. The app is built and tested |

Commands `2` and `3`, Supabase, Wi-Fi and web dashboards are still future work.

## Part 2: Original instructions

### 1. Project Overview

I am starting a small IoT project as part of a bigger personal goal: combining software development, electronics, Arduino, and eventually woodworking to create smart physical products.

My first project is intentionally simple:

**Control an external LED connected to an Arduino Uno using Bluetooth from a computer, and eventually from a Flutter mobile application.**

I want to build this progressively, understand every step, and test each component before moving forward.

Do not jump ahead or introduce unnecessary complexity.

For now, focus ONLY on establishing reliable Bluetooth communication between the Arduino Uno and the HC-06 module, then controlling an external LED.

Flutter development will come later, after Bluetooth communication is successfully tested.

### 2. Current Hardware

The hardware I currently own:

- Arduino Uno.
- HC-06 Bluetooth serial module (4-pin breakout board).
- External LED.
- 220Ω or 330Ω resistor for the LED.
- Breadboard.
- Jumper wires.
- USB cable for connecting Arduino to my Windows computer.
- Resistors for the Bluetooth voltage divider (1kΩ and 2kΩ, if available).

I have already installed Arduino IDE 2.3.11.

I have successfully connected my Arduino Uno to my computer and uploaded a basic LED blinking program.

The following code worked successfully:

```cpp
void setup() {
  pinMode(13, OUTPUT);
}

void loop() {
  digitalWrite(13, HIGH);
  delay(1000);
  digitalWrite(13, LOW);
  delay(1000);
}
```

I have therefore confirmed that:

- Arduino IDE is installed and working.
- Arduino Uno is recognized by my computer.
- Code uploads successfully.
- The Arduino can control an LED.

The next task is Bluetooth communication.

### 3. Hardware Architecture

The intended architecture:

```
Windows Computer
       |
       | Bluetooth
       |
     HC-06
       |
       | Serial Communication
       |
   Arduino Uno
       |
       | Digital Output (Pin 8)
       |
      LED
```

Eventually, the Windows computer will be replaced by a Flutter mobile application:

```
Flutter Mobile Application
          |
          | Bluetooth
          |
        HC-06
          |
          | Serial Communication
          |
      Arduino Uno
          |
          | Digital Output
          |
         LED
```

### 4. Bluetooth Module Information

The Bluetooth module is an HC-06 with a four-pin breakout board.

Its expected pins are:

- VCC
- GND
- TXD
- RXD

Important: The exact pin order on my physical breakout board has not yet been verified.

**Do not assume the pin order.**

Before connecting anything:

1. Explain how to identify the four pins.
2. Ask me to verify the printed labels and their left-to-right order.
3. Do not instruct me to apply power until the pinout is confirmed.
4. Explain the difference between the breakout board's power input and the bare Bluetooth module's voltage requirements.
5. Verify whether my specific breakout board supports 5V on VCC.

#### Intended Bluetooth wiring

Once the pinout and power requirements are confirmed:

| HC-06 Pin | Arduino Uno |
|---|---|
| VCC | 5V, only if breakout supports 5V input |
| GND | GND |
| TXD | Digital Pin 10 |
| RXD | Digital Pin 11 through a voltage divider |

#### Important voltage protection

The Arduino Uno uses 5V logic, while the HC-06 Bluetooth module uses 3.3V logic on its UART input.

Protect the HC-06 RXD input from the Arduino's 5V TX signal.

Use a voltage divider:

```
Arduino Uno D11
       |
       |
      1kΩ
       |
       +---------- HC-06 RXD
       |
      2kΩ
       |
      GND
```

This reduces the signal voltage to approximately 3.3V.

The HC-06 TXD output can connect directly to Arduino D10.

Explain the wiring before asking me to connect it.

### 5. External LED Wiring

I want to use digital pin 8 to control the external LED.

The intended connection:

```
Arduino Uno D8
      |
      |
   220Ω resistor
      |
      |
   LED Anode (+)
      |
      |
   LED Cathode (-)
      |
      |
     GND
```

Explain LED polarity:

- Longer leg: Anode (+).
- Shorter leg: Cathode (-).
- The resistor limits current and protects the LED.

Do not use pin 13 for this project because I want to control an external LED independently.

### 6. Arduino Programming

Use the SoftwareSerial library.

The intended serial configuration is:

```cpp
#include <SoftwareSerial.h>

SoftwareSerial bluetooth(10, 11);
```

Remember:

```cpp
SoftwareSerial bluetooth(RX, TX);
```

Therefore:

- Arduino D10 receives data from HC-06 TXD.
- Arduino D11 transmits data to HC-06 RXD.

#### Initial Arduino sketch

Use the following code as the starting point:

```cpp
#include <SoftwareSerial.h>

SoftwareSerial bluetooth(10, 11);

const int ledPin = 8;

void setup() {
  pinMode(ledPin, OUTPUT);

  digitalWrite(ledPin, LOW);

  Serial.begin(9600);
  bluetooth.begin(9600);

  Serial.println("Bluetooth LED Controller Ready!");
}

void loop() {

  if (bluetooth.available()) {

    char command = bluetooth.read();

    if (command == '1') {

      digitalWrite(ledPin, HIGH);

      Serial.println("LED ON");

    }
    else if (command == '0') {

      digitalWrite(ledPin, LOW);

      Serial.println("LED OFF");

    }
  }
}
```

The initial communication protocol:

| Command | Arduino Action |
|---|---|
| `1` | Turn LED ON |
| `0` | Turn LED OFF |

The expected Bluetooth baud rate is 9600, but verify it if communication fails.

Explain every important part of the code.

Do not introduce complicated abstractions or unnecessary libraries.

### 7. Testing Bluetooth on Windows

Before developing the Flutter application, I want to verify that the HC-06 communicates correctly with Arduino.

Guide me through these steps:

#### A. Pairing

1. Power the HC-06 after confirming its wiring.
2. Open Windows Bluetooth settings.
3. Search for available Bluetooth devices.
4. Pair with HC-06.
5. Explain that common pairing PINs are 1234 or 0000, depending on module configuration.

#### B. Identify the COM port

Explain how to:

1. Open Windows Device Manager.
2. Navigate to Ports (COM & LPT).
3. Identify the Bluetooth serial port.
4. Distinguish the outgoing COM port from the incoming COM port when both are listed.

#### C. Send Bluetooth commands

Use a serial terminal such as PuTTY or another suitable Bluetooth serial terminal.

Configure:

- Connection type: Serial.
- Serial line: The outgoing Bluetooth COM port.
- Speed: 9600.

Send `1`. Expected result: LED turns ON.

Send `0`. Expected result: LED turns OFF.

Important:

- The Arduino USB Serial Monitor and Bluetooth serial connection are separate communication channels.
- Do not attempt to open the same COM port in multiple applications simultaneously.
- The Bluetooth terminal should connect to the Bluetooth COM port, not the Arduino USB COM port.

### 8. Troubleshooting

If the project does not work, help me troubleshoot systematically.

Check the following:

1. Is the HC-06 receiving power?
2. Is its status LED blinking?
3. Is the module discoverable through Windows Bluetooth?
4. Has Windows successfully paired with it?
5. Are we using the correct outgoing Bluetooth COM port?
6. Is the baud rate correct?
7. Are TX and RX connected correctly?
8. Is the voltage divider connected correctly?
9. Is the Arduino sketch uploaded successfully?
10. Is the external LED wired with the correct polarity?

Do not randomly change wiring or baud rates without explaining why.

### 9. Development Rules

I want you to act as my technical project assistant and guide me through this project.

Follow these rules:

1. Work incrementally.
2. Explain the purpose of every important connection.
3. Explain the Arduino code rather than simply giving me code to copy.
4. Do not skip hardware verification.
5. Never assume hardware pinouts or electrical specifications that have not been verified.
6. Prioritize electrical safety.
7. Avoid unnecessary frameworks, libraries, and abstractions.
8. Do not introduce Flutter or Supabase yet.
9. Wait for my confirmation after each major hardware step before moving forward.
10. If something fails, troubleshoot the current step instead of moving to another one.

I am a Computer Science graduate and full-stack developer. I know programming, but I am learning electronics and Arduino development.

Therefore, explain electronics concepts clearly without unnecessarily simplifying programming concepts.

### 10. Future Project Direction (Context Only)

Once the Bluetooth LED controller works, I eventually want to expand the project.

My intended technology stack:

- **Flutter:** Android mobile application and potentially web dashboards.
- **Arduino:** Hardware control and electronics.
- **Bluetooth:** Initial direct communication between phone and Arduino.
- **Wi-Fi:** Future network-connected projects.
- **Supabase:** Optional database, authentication, device information, and history when needed.

Possible future projects:

- Multiple LED control.
- Smart room dashboard.
- Temperature and humidity monitoring.
- Motion sensors.
- Smart furniture.
- Wooden desks with integrated electronics and lighting.
- Smart cabinets and other woodworking projects.

These are future goals, NOT part of the current implementation.

For now, our only objective is:

**Successfully send Bluetooth commands from Windows to Arduino Uno through HC-06 and control an external LED.**

Start by helping me verify the HC-06 pinout and safely connect the hardware. Do not jump ahead.

### 11. Additional Technical Requirements

#### A. Hardware identification must come first

Before providing wiring instructions:

- Verify the exact Bluetooth module and breakout board.
- Do not assume pin order based on typical HC-06 modules.
- Verify whether the breakout board supports 5V input.
- Clearly distinguish module power voltage from UART logic voltage.
- Never connect Arduino 5V TX directly to HC-06 RXD.
- If the hardware cannot be positively identified, ask me for the necessary markings or measurements.

#### B. Keep the project organized

Even though this is a small project, maintain a clean structure.

Suggested structure:

```
ArduinoBluetoothLED/
│
├── arduino/
│   └── bluetooth_led/
│       └── bluetooth_led.ino
│
├── docs/
│   ├── wiring.md
│   ├── hardware.md
│   └── troubleshooting.md
│
└── README.md
```

Keep the Arduino code separate from future Flutter code.

#### C. Communication protocol

For the first version, use a simple character-based protocol:

- '1' = LED ON
- '0' = LED OFF

The Arduino should ignore unexpected characters.

Keep the protocol simple, but structure the code so that we can eventually add more commands, such as:

- '2' = Second LED ON
- '3' = Third LED ON
- 'S' = Request device status

Do not implement these additional commands yet.

#### D. Reliability and feedback

Eventually, I want the Arduino to send confirmation messages back through Bluetooth.

For example:

```
LED_ON
LED_OFF
```

For the first version, prioritize successful command reception and LED control. Then we can introduce acknowledgements and status synchronization.

#### E. Future Flutter compatibility

The eventual mobile application will be developed using Flutter.

Keep in mind:

- The first Flutter target is Android.
- The HC-06 uses Bluetooth Classic serial communication.
- Do not assume Bluetooth Classic SPP will work in Flutter Web or ordinary web browsers.
- Future web dashboards will likely use a Wi-Fi/network-based communication approach instead.
- Keep the hardware communication layer logically separate from the future application interface.

#### F. Documentation and learning

Whenever you provide code:

- Explain what it does.
- Explain any new electronics concepts.
- Explain why a particular pin or component is used.
- Document important wiring decisions.
- Avoid unnecessary complexity.

I want to understand the project, not just copy and paste code.

#### G. Git and project history

Treat this as a real development project.

Help me maintain meaningful Git commits after major working milestones, for example:

- Initial Arduino LED test.
- HC-06 hardware integration.
- Bluetooth communication working.
- LED control over Bluetooth.

Do not commit untested code as a completed milestone.
