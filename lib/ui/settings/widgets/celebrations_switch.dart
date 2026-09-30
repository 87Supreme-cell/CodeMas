import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/view_models/celebrations_viewmodel.dart';

/// The Celebrations on/off row in Settings.
class CelebrationsSwitch extends StatelessWidget {
  const CelebrationsSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final celebrations = context.watch<CelebrationsViewModel>();
    return SwitchListTile(
      key: const ValueKey('settings-celebrations'),
      secondary: const Icon(Icons.celebration_outlined),
      title: const Text('Celebrations'),
      subtitle: const Text(
        'CODEy cheers when you finish a lesson, a tour or earn a badge',
      ),
      value: celebrations.isOn,
      onChanged: celebrations.setOn,
    );
  }
}
