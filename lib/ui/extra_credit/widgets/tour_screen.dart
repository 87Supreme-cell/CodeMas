import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/project.dart';
import '../../../domain/models/teacher_notes.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/pill_chip.dart';
import '../../teacher/widgets/code_lines_view.dart';
import '../../teacher/widgets/help_sheet.dart';
import '../view_models/tour_viewmodel.dart';
import 'file_viewer.dart';
import 'tour_stop_question.dart';

/// A project's guided tour, one stop at a time, then the final score.
class TourScreen extends StatelessWidget {
  const TourScreen({required this.viewModel, super.key});

  final TourViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Tour'),
          leading: BackButton(
            onPressed: () => context.canPop()
                ? context.pop()
                : context.go(Routes.project(viewModel.projectId)),
          ),
        ),
        body: LoadStateView(
          command: viewModel.load,
          onRetry: viewModel.load.execute,
          errorMessage: projectLoadError,
          builder: (context) => ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => viewModel.isAtEnd
                ? _TourEnd(viewModel: viewModel)
                : _StopView(viewModel: viewModel),
          ),
        ),
      );
}

String _kindLabel(StopKind kind) => switch (kind) {
      StopKind.read => 'Read',
      StopKind.predict => 'Predict',
      StopKind.run => 'Run',
    };

String _linesLabel(LineRange lines) => lines.start == lines.end
    ? 'line ${lines.start}'
    : 'lines ${lines.start} to ${lines.end}';

class _StopView extends StatelessWidget {
  const _StopView({required this.viewModel});

  final TourViewModel viewModel;

  void _openHelp(BuildContext context, TourStop stop) => showHelpSheet(
        context,
        section: viewModel.sectionFor(stop),
        help: stop.help,
        createAsk: viewModel.askFor(stop),
        gate: viewModel.gateFor(stop),
        onCite: (target) => viewModel.goToStop(target.id),
      );

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final project = viewModel.project;
    final stop = viewModel.stop;
    final window = viewModel.window;
    final isDriver = project.isDriver(stop.file);
    return ListView(
      // A new list per stop, so each stop starts scrolled to the top.
      key: ValueKey('tour-${stop.id}'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Row(
          children: [
            Text(viewModel.positionText,
                key: const ValueKey('tour-position'),
                style: textTheme.labelLarge),
            const Spacer(),
            Text(viewModel.scoreText,
                key: const ValueKey('tour-score'), style: textTheme.labelLarge),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          stop.title,
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            PillChip(
              label: _kindLabel(stop.kind),
              foreground: palette.chipFg,
              background: palette.chipBg,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${stop.file}, ${_linesLabel(stop.lines)}',
                style: textTheme.bodySmall?.copyWith(color: palette.muted),
              ),
            ),
            TextButton(
              key: const ValueKey('open-file'),
              onPressed: () => showFileViewer(
                context,
                path: stop.file,
                text: viewModel.fileText(stop.file),
                isDriver: isDriver,
              ),
              child: const Text('Whole file'),
            ),
          ],
        ),
        if (isDriver) ...[
          const WrittenForTourLabel(),
          const SizedBox(height: 8),
        ],
        CodeLinesView(
          key: const ValueKey('tour-code'),
          lines: window.lines,
          firstLineNumber: window.firstLine,
          highlight: window.highlight,
        ),
        const SizedBox(height: 12),
        Text(stop.explanation,
            style: textTheme.bodyLarge?.copyWith(height: 1.5)),
        if (stop.question != null) ...[
          const SizedBox(height: 16),
          PredictCard(viewModel: viewModel),
        ],
        if (stop.run != null) ...[
          const SizedBox(height: 16),
          RunCard(key: ValueKey('run-${stop.id}'), viewModel: viewModel),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const ValueKey('tour-ask'),
            onPressed: () => _openHelp(context, stop),
            icon: const Icon(Icons.forum_outlined),
            label: const Text('Ask the teacher'),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            OutlinedButton(
              key: const ValueKey('tour-back'),
              onPressed: viewModel.isFirst ? null : viewModel.back,
              child: const Text('Back'),
            ),
            const SizedBox(width: 8),
            FilledButton(
              key: const ValueKey('tour-next'),
              onPressed: viewModel.next,
              child: Text(viewModel.isLast ? 'Finish' : 'Next'),
            ),
          ],
        ),
      ],
    );
  }
}

class _TourEnd extends StatelessWidget {
  const _TourEnd({required this.viewModel});

  final TourViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final best = viewModel.bestScore ?? 0;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        GlassPanel(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tour finished',
                style: textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                'Score ${viewModel.finalScore} / ${viewModel.maxScore}',
                key: const ValueKey('tour-final-score'),
                style: textTheme.titleLarge,
              ),
              Text(
                viewModel.isNewBest
                    ? 'A new best score!'
                    : 'Your best: $best / ${viewModel.maxScore}',
                key: const ValueKey('tour-best'),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    key: const ValueKey('tour-done'),
                    onPressed: () =>
                        context.go(Routes.project(viewModel.projectId)),
                    child: const Text('Back to the project'),
                  ),
                  OutlinedButton(
                    key: const ValueKey('tour-retake'),
                    onPressed: viewModel.retake,
                    child: const Text('Take the tour again'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
