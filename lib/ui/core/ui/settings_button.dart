import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';

/// App-bar gear that opens Settings.
///
/// [onReturn] runs once Settings closes, so a screen whose view model was
/// built before (e.g. showing progress Settings can reset) can reload.
class SettingsButton extends StatelessWidget {
  const SettingsButton({this.onReturn, super.key});

  final VoidCallback? onReturn;

  @override
  Widget build(BuildContext context) => IconButton(
        key: const ValueKey('settings-button'),
        tooltip: 'Settings',
        icon: const Icon(Icons.settings_outlined),
        onPressed: () async {
          await context.push(Routes.settings);
          onReturn?.call();
        },
      );
}
