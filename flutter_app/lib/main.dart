import 'package:material_ui/material_ui.dart';

import 'connection_test_screen.dart';
import 'core/connection/bluetooth_device_link.dart';

void main() {
  runApp(MainApp());
}

class MainApp extends StatelessWidget {
  MainApp({super.key});

  final _link = BluetoothDeviceLink();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Arduino LED',
      home: ConnectionTestScreen(link: _link),
    );
  }
}
