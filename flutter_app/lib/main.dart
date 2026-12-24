import 'package:material_ui/material_ui.dart';

import 'core/connection/bluetooth_device_link.dart';
import 'core/connection/device_link.dart';
import 'features/led/device_list_screen.dart';

void main() {
  // The one place that chooses how the app reaches devices.
  runApp(ArduinoLedApp(link: BluetoothDeviceLink()));
}

class ArduinoLedApp extends StatelessWidget {
  const ArduinoLedApp({super.key, required this.link});

  final DeviceLink link;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Arduino LED',
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.dark,
      ),
      home: DeviceListScreen(link: link),
    );
  }
}
