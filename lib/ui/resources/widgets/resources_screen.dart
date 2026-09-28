import 'package:flutter/material.dart';

import '../../../domain/models/language_profile.dart';
import '../../core/links/link_launcher.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/pill_chip.dart';
import '../../core/ui/tab_app_bar.dart';
import '../view_models/resources_viewmodel.dart';

class ResourcesScreen extends StatelessWidget {
  const ResourcesScreen({required this.viewModel, super.key});

  final ResourcesViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const TabAppBar(title: 'Resources'),
        body: LoadStateView(
          command: viewModel.load,
          onRetry: viewModel.load.execute,
          builder: (context) => ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              itemCount: viewModel.profiles.length + 1,
              separatorBuilder: (_, __) => const SizedBox(height: 14),
              itemBuilder: (context, index) => index == 0
                  ? Text(
                      'The official homes of each language. Links open in '
                      'your browser.',
                      style: Theme.of(context).textTheme.bodyLarge,
                    )
                  : _LanguageLinks(
                      profile: viewModel.profiles[index - 1],
                      isChosen: viewModel.profiles[index - 1].language ==
                          viewModel.focus,
                    ),
            ),
          ),
        ),
      );
}

class _LanguageLinks extends StatelessWidget {
  const _LanguageLinks({required this.profile, required this.isChosen});

  final LanguageProfile profile;
  final bool isChosen;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return GlassPanel(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    profile.name,
                    style: textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                if (isChosen)
                  PillChip(
                    label: 'YOUR LANGUAGE',
                    foreground: palette.chipFg,
                    background: palette.chipBg,
                  ),
              ],
            ),
          ),
          for (final link in profile.links)
            ListTile(
              key: ValueKey('link-${link.url}'),
              leading: Icon(_iconFor(link.kind), color: palette.accent),
              title: Text(link.label),
              subtitle: Text(_labelFor(link.kind)),
              trailing: const Icon(Icons.open_in_new, size: 18),
              onTap: () => openLink(context, link.url),
            ),
        ],
      ),
    );
  }
}

IconData _iconFor(LinkKind kind) => switch (kind) {
      LinkKind.officialSite => Icons.home_outlined,
      LinkKind.organization => Icons.groups_outlined,
      LinkKind.docs => Icons.description_outlined,
    };

String _labelFor(LinkKind kind) => switch (kind) {
      LinkKind.officialSite => 'Official site',
      LinkKind.organization => 'Organization',
      LinkKind.docs => 'Documentation',
    };
