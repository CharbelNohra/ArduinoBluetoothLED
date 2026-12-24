import 'package:flutter/services.dart';
import 'package:flutter_classic_bluetooth/flutter_classic_bluetooth.dart';

import 'device_link.dart';

/// [DeviceLink] over Bluetooth Classic serial, as used by the HC-06.
///
/// This is the only file that may import the Bluetooth package.
class BluetoothDeviceLink implements DeviceLink {
  final _bluetooth = FlutterClassicBluetooth();

  /// Handled in MainActivity.kt.
  static const _settingsChannel = MethodChannel('arduino_led/settings');

  static const _connectTimeout = Duration(seconds: 15);

  @override
  Future<List<LinkDevice>> availableDevices() => _translateErrors(() async {
    await _ensureReady();
    final devices = await _bluetooth.getPairedDevices();
    return [
      for (final device in devices)
        LinkDevice(id: device.address, name: device.displayName),
    ];
  });

  @override
  Future<DeviceConnection> connect(LinkDevice device) =>
      _translateErrors(() async {
        await _ensureReady();
        final connection = await _bluetooth.connect(
          address: device.id,
          timeout: _connectTimeout,
        );
        return _BluetoothConnection(connection);
      });

  @override
  Future<void> openSettings(LinkSettings page) async {
    switch (page) {
      case LinkSettings.devices:
        await _settingsChannel.invokeMethod<void>('openBluetoothSettings');
      case LinkSettings.app:
        await _bluetooth.openAppSettings();
    }
  }

  Future<void> _ensureReady() async {
    // The package cancels any running scan before it connects, and Android 12
    // or newer requires the scan permission for that. On older versions the
    // same request would show a location prompt, and connecting works without
    // it. Those are exactly the versions that need location to scan.
    final needsScan = !await _bluetooth.isLocationServiceRequired();
    final status = await _bluetooth.requestPermissions(
      permissions: {BtcPermission.connect, if (needsScan) BtcPermission.scan},
    );
    switch (status) {
      case BtcPermissionStatus.granted || BtcPermissionStatus.notRequired:
        break;
      case BtcPermissionStatus.denied:
        throw const LinkException(LinkFailure.permissionDenied);
      case BtcPermissionStatus.permanentlyDenied:
        throw const LinkException(LinkFailure.permissionBlocked);
    }

    // With Bluetooth off, Android reports an empty paired list and no error.
    if (!await _bluetooth.isEnabled()) {
      throw const LinkException(LinkFailure.radioOff);
    }
  }
}

class _BluetoothConnection implements DeviceConnection {
  _BluetoothConnection(this._connection);

  final BtcConnection _connection;
  bool _closed = false;

  @override
  // The package's stream is a Stream<Uint8List>. Without the cast, decoders
  // that expect a Stream<List<int>> compile but fail at runtime.
  Stream<List<int>> get incoming => _connection.input.cast<List<int>>();

  @override
  Future<void> send(List<int> bytes) async {
    if (_closed) throw const LinkException(LinkFailure.connectionLost);
    try {
      await _connection.output.writeBytes(bytes);
    } on PlatformException catch (e) {
      // Writes skip the package's own error conversion. A failed write on an
      // open serial link means the link is gone.
      throw LinkException(LinkFailure.connectionLost, '$e');
    }
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    try {
      await _connection.close();
    } on PlatformException {
      // The link had already dropped, so there is nothing left to close.
    } finally {
      _connection.dispose();
    }
  }
}

Future<T> _translateErrors<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on BtcException catch (e) {
    throw LinkException(_failureFor(e), '$e');
  }
}

LinkFailure _failureFor(BtcException e) => switch (e) {
  BtcPermissionException() => LinkFailure.permissionDenied,
  BtcDisabledException() => LinkFailure.radioOff,
  BtcTimeoutException() => LinkFailure.unreachable,
  BtcConnectionException(:final cause) => switch (cause) {
    BtcConnectFailure.permissionDenied => LinkFailure.permissionDenied,
    BtcConnectFailure.adapterOff => LinkFailure.radioOff,
    BtcConnectFailure.unreachable ||
    BtcConnectFailure.busy ||
    BtcConnectFailure.timeout => LinkFailure.unreachable,
    _ => LinkFailure.unknown,
  },
  _ => LinkFailure.unknown,
};
