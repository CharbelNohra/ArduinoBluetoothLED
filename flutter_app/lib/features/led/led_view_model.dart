import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/connection/device_link.dart';
import 'led_device.dart';

enum ConnectionStatus { disconnected, connecting, connected }

/// Holds everything the LED screen shows, and the actions it offers.
///
/// It never assumes a command worked: [led] changes only when the Arduino
/// reports a state.
class LedViewModel extends ChangeNotifier {
  LedViewModel({required this._link, required this.target});

  final DeviceLink _link;

  /// The device this screen controls.
  final LinkDevice target;

  LedDevice? _device;
  ConnectionStatus _status = ConnectionStatus.disconnected;
  LedState? _led;
  bool _isWaiting = false;
  bool _noReply = false;
  LinkFailure? _failure;
  bool _disposed = false;

  ConnectionStatus get status => _status;

  /// The last state the Arduino reported, or null if it is unknown.
  LedState? get led => _led;

  /// Whether a command is waiting for its reply.
  bool get isWaiting => _isWaiting;

  /// Whether the last command got no reply.
  bool get noReply => _noReply;

  /// Why the app is not connected, or null after a normal disconnect.
  LinkFailure? get failure => _failure;

  bool get canSend => _status == ConnectionStatus.connected && !_isWaiting;

  /// Connects, or reconnects, and asks for the current state.
  Future<void> connect() async {
    if (_disposed || _status != ConnectionStatus.disconnected) return;
    _status = ConnectionStatus.connecting;
    _failure = null;
    _noReply = false;
    _notify();

    final DeviceConnection connection;
    try {
      connection = await _link.connect(target);
    } on LinkException catch (e) {
      _status = ConnectionStatus.disconnected;
      _failure = e.failure;
      _notify();
      return;
    }
    if (_disposed) return connection.close();

    final device = _device = LedDevice(connection);
    device.reports.listen(
      (state) => _onReport(device, state),
      onDone: () => _onLost(device),
    );
    _status = ConnectionStatus.connected;
    await refresh();
  }

  Future<void> turnOn() => _send((device) => device.turnOn());

  Future<void> turnOff() => _send((device) => device.turnOff());

  Future<void> refresh() => _send((device) => device.requestState());

  Future<void> disconnect() async {
    final device = _device;
    if (device == null) return;
    _reset(failure: null);
    await device.close();
  }

  Future<void> openSettings(LinkSettings page) => _link.openSettings(page);

  Future<void> _send(Future<void> Function(LedDevice) command) async {
    final device = _device;
    if (device == null || _isWaiting) return;
    _isWaiting = true;
    _noReply = false;
    _notify();

    try {
      await command(device);
    } on NoReplyException {
      if (!identical(device, _device)) return;
      _led = null;
      _noReply = true;
    } on LinkException {
      _onLost(device);
    }
    // After a disconnect, this command no longer belongs to the screen.
    if (!identical(device, _device)) return;
    _isWaiting = false;
    _notify();
  }

  void _onReport(LedDevice device, LedState state) {
    if (!identical(device, _device)) return;
    _led = state;
    _noReply = false;
    _notify();
  }

  void _onLost(LedDevice device) {
    if (!identical(device, _device)) return;
    _reset(failure: LinkFailure.connectionLost);
    unawaited(device.close());
  }

  void _reset({required LinkFailure? failure}) {
    _device = null;
    _status = ConnectionStatus.disconnected;
    _led = null;
    _isWaiting = false;
    _noReply = false;
    _failure = failure;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    final device = _device;
    _device = null;
    if (device != null) unawaited(device.close());
    super.dispose();
  }
}
