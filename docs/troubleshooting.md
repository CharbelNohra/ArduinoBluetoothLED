# Troubleshooting

Change one thing at a time, and unplug USB before moving wires.

## Seen in this project

**Typing `1` in the Arduino Serial Monitor does nothing.**
This is expected. The Serial Monitor sends over USB, and the sketch reads commands only from Bluetooth on D10. Send commands from PuTTY and use the Serial Monitor to watch the `LED ON` and `LED OFF` messages.

**Strange characters appear before `Bluetooth LED Controller Ready!`.**
This was harmless noise from the Arduino resetting. If all the text is unreadable, set the Serial Monitor to 9600 baud.

**Typing `s` does nothing.**
The status command is a capital `S`. Lowercase is ignored.

**The app connects but shows "No reply from Arduino", while PuTTY shows replies.**
The Uno was running a different sketch, which answered `Status: LED OFF`. The app accepts only `LED_ON` and `LED_OFF`. Send `S` from PuTTY to see the exact reply, then upload `ArduinoBluetooth.ino` again. Saving the file does not change the board.

**The app shows the LED on after the Uno was reset.**
Resetting turns the LED off without telling the phone. Tap Refresh.

**`MissingPluginException` appears while debugging.**
The phone still has an older build. Hot reload and hot restart send only Dart code. After changing anything in `flutter_app/android/` or adding a package, stop with Shift+F5 and start again with F5.

**The Android build fails with "Could not close incremental caches".**
Kotlin's incremental cache failed with the packages on `C:` and the project on `D:`. `kotlin.incremental=false` in `flutter_app/android/gradle.properties` fixes it, so keep that line.

**The first Android build seems stuck.**
It downloads Gradle and the Android libraries, and took 33 minutes here. A later build took 12 seconds.

## If the app cannot connect

1. **Is HC-06 missing from the list?** Pair it in the phone's Bluetooth settings with PIN 1234, then refresh the list.
2. **Does it say the device did not answer?** Check that the HC-06 LED is blinking. If it is solid, something else is connected, such as PuTTY or another phone.
3. **Does it connect but get no reply?** Test the Arduino from PuTTY with the list below.

## If the Arduino stops working

Work from the top down. Each step relies on the ones before it.

1. **Is the HC-06 LED off?** Check VCC and GND.
2. **Is the HC-06 missing from Windows?** The module LED should be blinking. Set Bluetooth device discovery to Advanced and search again.
3. **Does pairing fail?** The PIN is 1234.
4. **Does PuTTY fail to open the port?** Use the Outgoing `HC-06 'Dev B'` port, not the Incoming one or the Arduino's USB port. Close any other program using it.
5. **Is the module LED still blinking with PuTTY open?** It turns solid when connected. Close PuTTY and open it again.
6. **Connected, but no `LED ON` in the Serial Monitor?** Check that HC-06 TXD goes to D10, that both boards share GND, and that PuTTY is set to 9600.
7. **`LED ON` appears, but the LED stays dark?** Commands are arriving, so the fault is on the LED side. Check that the resistor goes to the same pin as `LED_PIN` (13 in the tested version) and that the long leg faces the resistor.
8. **The LED switches, but no reply appears in PuTTY?** Commands arrive, so check the other direction: D11 through 1kΩ to HC-06 RXD, and RXD through 2kΩ to GND.
9. **Does the LED built into the Uno switch instead of the external one?** The sketch is using D13, but the external LED is on another pin or wired backwards. Make the wire and `LED_PIN` match, then check the LED's direction.
