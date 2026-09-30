import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/project.dart';
import '../../../routing/routes.dart';
import '../../core/links/link_launcher.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/pill_chip.dart';
import '../../core/ui/reload_when_revisited.dart';
import '../view_models/project_viewmodel.dart';
import 'file_viewer.dart';

/// A project's header and attribution, its files and the tour button.
class ProjectScreen extends StatelessWidget {
  const ProjectScreen({required this.viewModel, super.key});

  final ProjectViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Project'),
          leading: BackButton(
            onPressed: () => context.canPop()
                ? context.pop()
                : context.go(Routes.extraCredit),
          ),
        ),
        body: ReloadWhenRevisited(
          // The tour above saves its position and score as it goes.
          onRevisit: viewModel.reloadRecord,
          child: LoadStateView(
            command: viewModel.load,
            onRetry: viewModel.load.execute,
            builder: (context) => ListenableBuilder(
              listenable: viewModel,
              builder: (context, _) => _ProjectBody(viewModel: viewModel),
            ),
          ),
        ),
      );
}

class _ProjectBody extends StatelessWidget {
  const _ProjectBody({required this.viewModel});

  final ProjectViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final project = viewModel.project;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _Header(viewModel: viewModel),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            key: const ValueKey('start-tour'),
            onPressed: () => context.go(Routes.tour(project.id)),
            icon: const Icon(Icons.flag_outlined),
            label: Text(viewModel.tourLabel),
          ),
        ),
        const SizedBox(height: 24),
        Text('Files', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        LoadStateView(
          command: viewModel.loadFiles,
          onRetry: viewModel.loadFiles.execute,
          errorMessage: projectLoadError,
          builder: (context) => _FileList(viewModel: viewModel),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.viewModel});

  final ProjectViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final project = viewModel.project;
    final best = viewModel.record.bestScore;
    final muted = textTheme.bodySmall?.copyWith(color: palette.muted);
    return GlassPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            project.title,
            style:
                textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          PillChip(
            label: project.language.label,
            foreground: palette.chipFg,
            background: palette.chipBg,
          ),
          const SizedBox(height: 8),
          Text(project.summary, style: textTheme.bodyMedium),
          if (project.excerpt case final excerpt?) ...[
            const SizedBox(height: 8),
            Text(excerpt, style: textTheme.bodyMedium),
          ],
          const SizedBox(height: 12),
          Text('${project.licence} licence · ${project.copyright}',
              style: muted),
          Text(
            'From ${project.repo} at commit ${project.commit.substring(0, 7)}',
            style: muted,
          ),
          if (best != null)
            Text('Best score $best / ${viewModel.maxScore}',
                key: const ValueKey('project-best'), style: muted),
          TextButton.icon(
            key: const ValueKey('view-original'),
            onPressed: () => openLink(context, project.originalUrl),
            icon: const Icon(Icons.open_in_new),
            label: const Text('View the original'),
          ),
        ],
      ),
    );
  }
}

class _FileList extends StatelessWidget {
  const _FileList({required this.viewModel});

  final ProjectViewModel viewModel;

  String _subtitle(Project project, String path) {
    final lines = '${viewModel.lineCount(path)} lines';
    return project.isDriver(path) ? 'Written for this tour · $lines' : lines;
  }

  @override
  Widget build(BuildContext context) {
    final project = viewModel.project;
    return Column(
      children: [
        for (final path in project.allPaths)
          ListTile(
            key: ValueKey('file-$path'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.description_outlined),
            title: Text(path),
            subtitle: Text(_subtitle(project, path)),
            onTap: () => showFileViewer(
              context,
              path: path,
              text: viewModel.files[path] ?? '',
              isDriver: project.isDriver(path),
            ),
          ),
      ],
    );
  }
}
