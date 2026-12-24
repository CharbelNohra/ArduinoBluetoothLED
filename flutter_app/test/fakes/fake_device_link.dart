import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:arduino_led/core/connection/device_link.dart';

const testDevice = LinkDevice(id: '00:00:00:00:00:01', name: 'HC-06');

class FakeDeviceLink implements DeviceLink {
  /// Thrown by the next connect calls when set.
  LinkFailure? connectFailure;

  /// Holds connect calls open until completed, when set.
  Completer<void>? connectGate;

  final connections = <FakeConnection>[];

  List<LinkDevice> devices = [testDevice];

  /// Thrown by the next list calls when set.
  LinkFailure? listFailure;

  int listCalls = 0;
  final openedSettings = <LinkSettings>[];

  @override
  Future<List<LinkDevice>> availableDevices() async {
    listCalls++;
    final failure = listFailure;
    if (failure != null) throw LinkException(failure);
    return devices;
  }

  @override
  Future<void> openSettings(LinkSettings page) async =>
      openedSettings.add(page);

  @override
  Future<DeviceConnection> connect(LinkDevice device) async {
    await connectGate?.future;
    final failure = connectFailure;
    if (failure != null) throw LinkException(failure);
    final connection = FakeConnection();
    connections.add(connection);
    return connection;
  }
}

class FakeConnection implements DeviceConnection {
  // Uint8List, like the real package. The type matters: some decoders accept
  // Stream<List<int>> but fail at runtime on Stream<Uint8List>.
  final _incoming = StreamController<Uint8List>();

  final sent = <String>[];
  bool failSends = false;
  bool isClosed = false;

  @override
  Stream<List<int>> get incoming => _incoming.stream;

  @override
  Future<void> send(List<int> bytes) async {
    if (failSends) throw const LinkException(LinkFailure.connectionLost);
    sent.add(latin1.decode(bytes));
  }

  @override
  Future<void> close() async {
    isClosed = true;
    drop();
  }

  /// Delivers [text] as one piece, exactly as given.
  void receive(String text) =>
      _incoming.add(Uint8List.fromList(latin1.encode(text)));

  /// Ends the connection from the device's side.
  void drop() {
    if (!_incoming.isClosed) unawaited(_incoming.close());
  }
}
