import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'core/connection/device_link.dart';

/// Temporary screen for step 2 of the plan: proves that the phone can talk to
/// the HC-06. The real screens replace it in step 4.
class ConnectionTestScreen extends StatefulWidget {
  const ConnectionTestScreen({super.key, required this.link});

  final DeviceLink link;

  @override
  State<ConnectionTestScreen> createState() => _ConnectionTestScreenState();
}

class _ConnectionTestScreenState extends State<ConnectionTestScreen> {
  final _log = <String>[];
  List<LinkDevice> _devices = [];
  DeviceConnection? _connection;
  bool _busy = false;

  @override
  void dispose() {
    _connection?.close();
    super.dispose();
  }

  void _addLog(String text) {
    if (!mounted) return;
    final time = DateTime.now().toString().substring(11, 23);
    setState(() => _log.insert(0, '$time  $text'));
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on LinkException catch (e) {
      _addLog('ERROR $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _listDevices() => _run(() async {
    final devices = await widget.link.availableDevices();
    if (!mounted) return;
    setState(() => _devices = devices);
    _addLog('Found ${devices.length} paired device(s)');
  });

  Future<void> _connect(LinkDevice device) => _run(() async {
    _addLog('Connecting to ${device.name}...');
    final connection = await widget.link.connect(device);
    if (!mounted) return connection.close();
    setState(() => _connection = connection);
    _addLog('Connected');
    connection.incoming
        .transform(latin1.decoder)
        .transform(const LineSplitter())
        .listen(
          (line) => _addLog('Received: $line'),
          onError: (Object e) => _addLog('ERROR $e'),
          onDone: () => _onConnectionEnded(connection),
        );
    await _send('S');
  });

  void _onConnectionEnded(DeviceConnection connection) {
    unawaited(connection.close());
    if (!mounted) return;
    setState(() => _connection = null);
    _addLog('Connection ended');
  }

  Future<void> _send(String command) async {
    await _connection?.send(latin1.encode(command));
    _addLog('Sent: $command');
  }

  @override
  Widget build(BuildContext context) {
    final connection = _connection;
    return Scaffold(
      appBar: AppBar(title: const Text('Connection test')),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_busy) const LinearProgressIndicator(),
            if (connection == null) ...[
              Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  onPressed: _busy ? null : _listDevices,
                  child: const Text('Show paired devices'),
                ),
              ),
              Expanded(
                child: ListView(
                  children: [
                    for (final device in _devices)
                      ListTile(
                        title: Text(device.name),
                        enabled: !_busy,
                        onTap: () => _connect(device),
                      ),
                  ],
                ),
              ),
            ] else
              Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final command in ['S', '1', '0'])
                      FilledButton(
                        onPressed: _busy
                            ? null
                            : () => _run(() => _send(command)),
                        child: Text('Send $command'),
                      ),
                    OutlinedButton(
                      onPressed: _busy ? null : () => _run(connection.close),
                      child: const Text('Disconnect'),
                    ),
                  ],
                ),
              ),
            const Divider(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [for (final entry in _log) Text(entry)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
