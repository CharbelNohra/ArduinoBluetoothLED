import 'package:material_ui/material_ui.dart';

import '../../core/connection/device_link.dart';

/// Explains a [failure] and offers what the user can do about it.
class LinkFailureMessage extends StatelessWidget {
  const LinkFailureMessage({
    super.key,
    required this.failure,
    required this.retryLabel,
    required this.onRetry,
    required this.onOpenSettings,
  });

  final LinkFailure failure;
  final String retryLabel;
  final VoidCallback onRetry;
  final ValueChanged<LinkSettings> onOpenSettings;

  String get _text => switch (failure) {
    LinkFailure.permissionDenied =>
      'The app needs the Nearby devices permission to talk to the HC-06.',
    LinkFailure.permissionBlocked =>
      'The app needs the Nearby devices permission to talk to the HC-06. '
          'Allow it under Permissions in the app settings.',
    LinkFailure.radioOff => 'Bluetooth is off. Turn it on to continue.',
    LinkFailure.unreachable =>
      'The device did not answer. Check that it has power, is in range and '
          'is not connected to another phone or PC.',
    LinkFailure.connectionLost => 'The connection was lost.',
    LinkFailure.unknown => 'Something went wrong with the connection.',
  };

  @override
  Widget build(BuildContext context) {
    final settings = failure.settings;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.error_outline,
          size: 40,
          color: Theme.of(context).colorScheme.error,
        ),
        const SizedBox(height: 12),
        Text(_text, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        if (settings != null) ...[
          FilledButton(
            onPressed: () => onOpenSettings(settings),
            child: Text(switch (settings) {
              LinkSettings.devices => 'Open Bluetooth settings',
              LinkSettings.app => 'Open app settings',
            }),
          ),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: onRetry, child: Text(retryLabel)),
        ] else
          FilledButton(onPressed: onRetry, child: Text(retryLabel)),
      ],
    );
  }
}
