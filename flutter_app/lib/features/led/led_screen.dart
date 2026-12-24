import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/connection/device_link.dart';
import 'led_device.dart';
import 'led_view_model.dart';
import 'link_failure_message.dart';

/// Connects to [target] and controls its LED until the screen is closed.
class LedScreen extends StatefulWidget {
  const LedScreen({super.key, required this.link, required this.target});

  final DeviceLink link;
  final LinkDevice target;

  @override
  State<LedScreen> createState() => _LedScreenState();
}

class _LedScreenState extends State<LedScreen> {
  late final _viewModel = LedViewModel(
    link: widget.link,
    target: widget.target,
  );
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The LED may have changed while the app was in the background.
    _lifecycle = AppLifecycleListener(onResume: _viewModel.refresh);
    unawaited(_viewModel.connect());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.target.name)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ListenableBuilder(
              listenable: _viewModel,
              builder: (context, _) => switch (_viewModel.status) {
                ConnectionStatus.connecting => const _Connecting(),
                ConnectionStatus.connected => _Controls(_viewModel),
                ConnectionStatus.disconnected => _Disconnected(_viewModel),
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Connecting extends StatelessWidget {
  const _Connecting();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        CircularProgressIndicator(),
        SizedBox(height: 16),
        Text('Connecting'),
      ],
    );
  }
}

class _Disconnected extends StatelessWidget {
  const _Disconnected(this.viewModel);

  final LedViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final failure = viewModel.failure;
    if (failure != null) {
      return LinkFailureMessage(
        failure: failure,
        retryLabel: 'Reconnect',
        onRetry: viewModel.connect,
        onOpenSettings: viewModel.openSettings,
      );
    }
    return Column(
      children: [
        const Text('Disconnected'),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: viewModel.connect,
          child: const Text('Reconnect'),
        ),
      ],
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls(this.viewModel);

  final LedViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final led = viewModel.led;
    final canSend = viewModel.canSend;
    return Column(
      children: [
        const Text('Connected'),
        const SizedBox(height: 24),
        Icon(
          led == LedState.on ? Icons.lightbulb : Icons.lightbulb_outline,
          size: 120,
          color: led == LedState.on ? Colors.amber : colors.outline,
        ),
        const SizedBox(height: 8),
        Text(switch (led) {
          LedState.on => 'LED is on',
          LedState.off => 'LED is off',
          null when viewModel.isWaiting => 'Checking',
          null => 'LED state unknown',
        }, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        // Always present, so the buttons do not move when it appears.
        Text(
          viewModel.noReply ? 'No reply from Arduino' : '',
          style: TextStyle(color: colors.error),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: canSend ? viewModel.turnOn : null,
                child: const Text('On'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: FilledButton(
                onPressed: canSend ? viewModel.turnOff : null,
                child: const Text('Off'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: canSend ? viewModel.refresh : null,
          icon: const Icon(Icons.refresh),
          label: const Text('Refresh'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: viewModel.disconnect,
          child: const Text('Disconnect'),
        ),
      ],
    );
  }
}
