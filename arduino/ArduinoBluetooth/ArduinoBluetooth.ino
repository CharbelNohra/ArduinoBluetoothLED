#include <SoftwareSerial.h>

SoftwareSerial bluetooth(10, 11); // RX = D10 <- HC-06 TXD, TX = D11 -> divider -> RXD
const int LED_PIN = 13;

void handleCommand(char c) {
  switch (c) {
    case '1':
      digitalWrite(LED_PIN, HIGH);
      Serial.println("LED ON");      // to USB: Serial Monitor
      bluetooth.println("LED_ON");   // to Bluetooth: PuTTY
      break;
    case '0':
      digitalWrite(LED_PIN, LOW);
      Serial.println("LED OFF");     // to USB: Serial Monitor
      bluetooth.println("LED_OFF");  // to Bluetooth: PuTTY
      break;
    case 'S':                        // report the state, do not change it
      if (digitalRead(LED_PIN) == HIGH) {
        Serial.println("STATUS: LED ON");
        bluetooth.println("LED_ON");
      } else {
        Serial.println("STATUS: LED OFF");
        bluetooth.println("LED_OFF");
      }
      break;
    default:
      break; // ignore anything else, such as Enter (\r \n)
  }
}

void setup() {
  pinMode(LED_PIN, OUTPUT);
  digitalWrite(LED_PIN, LOW);   // start in a known state
  Serial.begin(9600);           // USB link to the PC, for debugging
  bluetooth.begin(9600);        // HC-06 factory default baud
  Serial.println("Bluetooth LED Controller Ready!");
}

void loop() {
  while (bluetooth.available()) {
    handleCommand(bluetooth.read());
  }
}
