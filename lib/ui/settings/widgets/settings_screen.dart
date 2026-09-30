import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../routing/routes.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/theme_picker.dart';
import '../../core/view_models/session_viewmodel.dart';
import '../../core/view_models/theme_viewmodel.dart';
import '../view_models/settings_viewmodel.dart';
import 'ai_teacher_section.dart';
import 'celebrations_switch.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({required this.viewModel, super.key});

  final SettingsViewModel viewModel;

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset progress?'),
        content: const Text(
          "This clears every lesson's progress, quiz scores and finished "
          'tutor sessions, and removes the Resume card. Your theme and '
          'language stay as they are.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('confirm-reset'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    await viewModel.resetProgress.execute();
    messenger.showSnackBar(SnackBar(
      content: Text(viewModel.resetProgress.completed
          ? 'Progress reset'
          : "Couldn't reset progress. Please try again."),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeViewModel>().choice;
    final language = context.watch<SessionViewModel>().language;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          GlassPanel(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                ListTile(
                  key: const ValueKey('settings-theme'),
                  leading: const Icon(Icons.palette_outlined),
                  title: const Text('Theme'),
                  subtitle: Text(theme.label),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showThemePicker(context),
                ),
                ListTile(
                  key: const ValueKey('settings-language'),
                  leading: const Icon(Icons.code),
                  title: const Text('Language'),
                  subtitle: Text(language?.label ?? 'Not chosen yet'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go(Routes.home),
                ),
                const CelebrationsSwitch(),
                ListTile(
                  key: const ValueKey('settings-reset'),
                  leading: const Icon(Icons.restart_alt),
                  title: const Text('Reset progress'),
                  subtitle:
                      const Text('Clears lesson progress and quiz scores'),
                  onTap: () => _confirmReset(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AiTeacherSection(create: viewModel.aiSettings),
        ],
      ),
    );
  }
}
