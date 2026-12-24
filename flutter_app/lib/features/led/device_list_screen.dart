import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/connection/device_link.dart';
import 'device_list_view_model.dart';
import 'led_screen.dart';
import 'link_failure_message.dart';

/// Lists the devices paired with the phone. Tapping one opens [LedScreen].
class DeviceListScreen extends StatefulWidget {
  const DeviceListScreen({super.key, required this.link});

  final DeviceLink link;

  @override
  State<DeviceListScreen> createState() => _DeviceListScreenState();
}

class _DeviceListScreenState extends State<DeviceListScreen> {
  late final _viewModel = DeviceListViewModel(widget.link);
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _viewModel.onAppResumed);
    unawaited(_viewModel.load());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  void _openDevice(LinkDevice device) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LedScreen(link: widget.link, target: device),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Choose device'),
          actions: [
            IconButton(
              tooltip: 'Refresh list',
              onPressed: _viewModel.isLoading ? null : _viewModel.load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: SafeArea(child: _body()),
      ),
    );
  }

  Widget _body() {
    if (_viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final failure = _viewModel.failure;
    if (failure != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: LinkFailureMessage(
            failure: failure,
            retryLabel: 'Try again',
            onRetry: _viewModel.load,
            onOpenSettings: _viewModel.openSettings,
          ),
        ),
      );
    }
    final devices = _viewModel.devices;
    return ListView(
      children: [
        if (devices.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'No paired devices. Pair the HC-06 in Bluetooth settings. '
              'The PIN is usually 1234 or 0000.',
              textAlign: TextAlign.center,
            ),
          ),
        for (final device in devices)
          ListTile(
            leading: const Icon(Icons.bluetooth),
            title: Text(device.name),
            subtitle: Text(device.id),
            onTap: () => _openDevice(device),
          ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.settings),
          title: const Text('Open Bluetooth settings'),
          subtitle: const Text('Pair a device that is not listed'),
          onTap: () => _viewModel.openSettings(LinkSettings.devices),
        ),
      ],
    );
  }
}
