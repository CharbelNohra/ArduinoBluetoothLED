import 'package:flutter/foundation.dart';

import '../../core/connection/device_link.dart';

/// Holds what the choose device screen shows.
class DeviceListViewModel extends ChangeNotifier {
  DeviceListViewModel(this._link);

  final DeviceLink _link;

  List<LinkDevice> _devices = const [];
  bool _isLoading = false;
  LinkFailure? _failure;
  bool _openedSettings = false;
  bool _disposed = false;

  List<LinkDevice> get devices => _devices;
  bool get isLoading => _isLoading;

  /// Why the devices could not be listed, or null if they were.
  LinkFailure? get failure => _failure;

  Future<void> load() async {
    if (_isLoading) return;
    _isLoading = true;
    _notify();
    try {
      _devices = await _link.availableDevices();
      _failure = null;
    } on LinkException catch (e) {
      _devices = const [];
      _failure = e.failure;
    }
    _isLoading = false;
    _notify();
  }

  Future<void> openSettings(LinkSettings page) {
    _openedSettings = true;
    return _link.openSettings(page);
  }

  /// Call when the app returns to the foreground.
  ///
  /// Reloads only after a trip to the settings. Closing the permission prompt
  /// also counts as returning, and reloading then would ask again at once.
  Future<void> onAppResumed() async {
    if (!_openedSettings) return;
    _openedSettings = false;
    await load();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
