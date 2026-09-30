import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/pill_chip.dart';
import '../../core/ui/reload_when_revisited.dart';
import '../../core/ui/tab_app_bar.dart';
import '../view_models/extra_credit_viewmodel.dart';

const String _intro = 'Guided tours of small, real open-source projects. '
    'Read the code stop by stop, predict what it does, and see what it '
    'prints.';

/// The Extra credit tab: one card per project, the chosen language first.
class ExtraCreditScreen extends StatelessWidget {
  const ExtraCreditScreen({required this.viewModel, super.key});

  final ExtraCreditViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const TabAppBar(title: 'Extra credit'),
        body: ReloadWhenRevisited(
          // A finished tour changes a best score.
          onRevisit: viewModel.load.execute,
          child: LoadStateView(
            command: viewModel.load,
            onRetry: viewModel.load.execute,
            builder: (context) => ListenableBuilder(
              listenable: viewModel,
              builder: (context, _) => _ProjectList(cards: viewModel.cards),
            ),
          ),
        ),
      );
}

class _ProjectList extends StatelessWidget {
  const _ProjectList({required this.cards});

  final List<ProjectCard> cards;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(_intro, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 16),
          if (cards.isEmpty)
            const Text('No projects yet.')
          else
            for (final card in cards) ...[
              _ProjectCardView(card: card),
              const SizedBox(height: 12),
            ],
        ],
      );
}

class _ProjectCardView extends StatelessWidget {
  const _ProjectCardView({required this.card});

  final ProjectCard card;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final project = card.project;
    final best = card.record.bestScore;
    return GlassPanel(
      inkKey: ValueKey('project-card-${project.id}'),
      onTap: () => context.go(Routes.project(project.id)),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  project.title,
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              PillChip(
                label: project.language.label,
                foreground: palette.chipFg,
                background: palette.chipBg,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(project.summary, style: textTheme.bodyMedium),
          const SizedBox(height: 8),
          Text(
            '${card.fileCount} files · ${project.licence}',
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          ),
          Text(
            best == null
                ? 'Not toured yet'
                : 'Best score $best / ${card.maxScore}',
            key: ValueKey('best-${project.id}'),
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          ),
        ],
      ),
    );
  }
}
