import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/language_profile.dart';
import '../../../routing/routes.dart';
import '../../core/links/link_launcher.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/theme_picker.dart';
import '../../core/view_models/session_viewmodel.dart';
import '../view_models/language_profile_viewmodel.dart';

class LanguageProfileScreen extends StatelessWidget {
  const LanguageProfileScreen({required this.viewModel, super.key});

  final LanguageProfileViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => Text(viewModel.profile?.name ?? ''),
          ),
          actions: const [ThemePickerButton()],
        ),
        body: LoadStateView(
          command: viewModel.load,
          onRetry: viewModel.load.execute,
          errorMessage: "Couldn't find that language.",
          builder: (context) => _ProfileBody(profile: viewModel.profile!),
        ),
      );
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({required this.profile});

  final LanguageProfile profile;

  Future<void> _start(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final saved =
        await context.read<SessionViewModel>().choose(profile.language);
    if (!saved) {
      messenger.showSnackBar(const SnackBar(
        content: Text("Your choice couldn't be saved; it applies until the "
            'app restarts.'),
      ));
    }
    if (context.mounted) context.go(Routes.learn);
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final official = profile.officialSite;
    // Not lazy: the page is short, and every part should be reachable.
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              '${profile.name} at a glance',
              style: textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 6),
          Text(profile.tagline,
              style: textTheme.bodyLarge?.copyWith(color: palette.muted)),
          const SizedBox(height: 16),
          _ListPanel(
            title: 'Typically used for',
            items: profile.usedFor,
            icon: Icons.arrow_right,
            color: palette.accent,
          ),
          const SizedBox(height: 14),
          _ListPanel(
            title: 'Pros',
            items: profile.pros,
            icon: Icons.add_circle_outline,
            color: palette.correct,
          ),
          const SizedBox(height: 14),
          _ListPanel(
            title: 'Cons',
            items: profile.cons,
            icon: Icons.remove_circle_outline,
            color: palette.incorrect,
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const ValueKey('official-link'),
              onPressed: () => openLink(context, official.url),
              icon: const Icon(Icons.open_in_new),
              label: Text('Official home: ${official.label}'),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('start-learning'),
            onPressed: () => _start(context),
            child: Text('Start learning ${profile.name}'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: const ValueKey('pick-another'),
            onPressed: () => context.go(Routes.home),
            child: const Text('Pick another'),
          ),
        ],
      ),
    );
  }
}

class _ListPanel extends StatelessWidget {
  const _ListPanel({
    required this.title,
    required this.items,
    required this.icon,
    required this.color,
  });

  final String title;
  final List<String> items;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(title,
                style: textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 10),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 20, color: color),
                  const SizedBox(width: 10),
                  Expanded(child: Text(item, style: textTheme.bodyMedium)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
