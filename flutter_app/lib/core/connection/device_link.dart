/// The only way the rest of the app reaches a device.
///
/// Nothing here mentions Bluetooth packages, so a Wi-Fi version could be added
/// by implementing these interfaces.
library;

/// A device the app can connect to.
class LinkDevice {
  const LinkDevice({required this.id, required this.name});

  /// Identifies the device to the link, such as a Bluetooth address.
  final String id;
  final String name;
}

/// Finds devices and opens connections to them.
abstract interface class DeviceLink {
  /// Throws a [LinkException] if the devices cannot be listed.
  Future<List<LinkDevice>> availableDevices();

  /// Throws a [LinkException] if the connection cannot be opened.
  Future<DeviceConnection> connect(LinkDevice device);

  /// Opens a page of the phone's settings, leaving the app.
  Future<void> openSettings(LinkSettings page);
}

enum LinkSettings {
  /// Where devices are added and the radio is switched on.
  devices,

  /// This app's own page, where a blocked permission can be allowed.
  app,
}

/// One open connection.
abstract interface class DeviceConnection {
  /// Raw bytes, in whatever pieces they arrive. Listen once.
  ///
  /// The stream ends when the connection closes or is lost.
  Stream<List<int>> get incoming;

  /// Throws a [LinkException] if the bytes cannot be sent.
  Future<void> send(List<int> bytes);

  /// Safe to call more than once, and after the connection is lost.
  Future<void> close();
}

enum LinkFailure {
  /// Refused, but the user can be asked again.
  permissionDenied,

  /// Refused for good. Only the phone's app settings can change it.
  permissionBlocked,

  /// The phone's radio is switched off.
  radioOff,

  /// The device did not answer, or another phone or PC is using it.
  unreachable,

  /// The connection was lost while in use.
  connectionLost,

  unknown;

  /// The settings page where the user can fix this, if there is one.
  LinkSettings? get settings => switch (this) {
    permissionBlocked => LinkSettings.app,
    radioOff => LinkSettings.devices,
    _ => null,
  };
}

class LinkException implements Exception {
  const LinkException(this.failure, [this.detail = '']);

  final LinkFailure failure;

  /// Technical text for debugging, not for display to users.
  final String detail;

  @override
  String toString() => 'LinkException(${failure.name}): $detail';
}
