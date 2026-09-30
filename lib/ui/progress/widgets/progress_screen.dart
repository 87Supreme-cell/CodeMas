import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/finish_line.dart';
import '../../../domain/models/progress_report.dart';
import '../../../routing/routes.dart';
import '../../../utils/relative_day.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/finish_line_bar.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../view_models/progress_viewmodel.dart';
import 'badge_grid.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({required this.viewModel, super.key});

  final ProgressViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Progress'),
          leading: BackButton(
            onPressed: () =>
                context.canPop() ? context.pop() : context.go(Routes.home),
          ),
        ),
        body: LoadStateView(
          command: viewModel.load,
          onRetry: viewModel.load.execute,
          builder: (context) => ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => _ProgressBody(viewModel: viewModel),
          ),
        ),
      );
}

class _ProgressBody extends StatelessWidget {
  const _ProgressBody({required this.viewModel});

  final ProgressViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final report = viewModel.report;
    final language = viewModel.language;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        if (language != null) ...[
          SegmentedButton<bool>(
            key: const ValueKey('progress-filter'),
            segments: [
              ButtonSegment(value: false, label: Text(language.label)),
              const ButtonSegment(value: true, label: Text('All languages')),
            ],
            selected: {viewModel.showAll},
            onSelectionChanged: (selected) =>
                viewModel.setShowAll(selected.first),
          ),
          const SizedBox(height: 16),
        ],
        _Summary(report: report, viewModel: viewModel),
        const SizedBox(height: 16),
        if (viewModel.finishLine case final line?) ...[
          _FinishLineSection(line: line),
          const SizedBox(height: 16),
        ],
        if (report.rows.isEmpty)
          const Text('No lessons for this language yet.')
        else
          for (final row in report.rows) ...[
            _LessonRow(row: row),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

/// The bar, the badges and, once finished, the way to the certificate.
class _FinishLineSection extends StatelessWidget {
  const _FinishLineSection({required this.line});

  final FinishLine line;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FinishLineBar(
            key: const ValueKey('progress-finish-line'),
            stepsDone: line.stepsDone,
            stepCount: line.stepCount,
          ),
          const SizedBox(height: 16),
          BadgeGrid(line: line),
          if (line.isFinished) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const ValueKey('view-certificate'),
              onPressed: () => context.push(Routes.finished),
              icon: const Icon(Icons.workspace_premium_outlined),
              label: const Text('View certificate'),
            ),
          ],
        ],
      );
}

class _Summary extends StatelessWidget {
  const _Summary({required this.report, required this.viewModel});

  final ProgressReport report;
  final ProgressViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final average = report.averageQuizPercent;
    return GlassPanel(
      padding: const EdgeInsets.all(18),
      child: Wrap(
        spacing: 32,
        runSpacing: 16,
        children: [
          _Stat(
            key: const ValueKey('lessons-done'),
            value: '${report.lessonsDone} of ${report.rows.length}',
            label: 'lessons done',
          ),
          _Stat(
            value: '${report.sectionsRead} of ${report.sectionCount}',
            label: 'sections read',
          ),
          _Stat(
            value: average == null ? 'No quizzes yet' : '${average.round()}%',
            label: 'quiz average',
          ),
          if (viewModel.projectCount > 0)
            _Stat(
              key: const ValueKey('projects-toured'),
              value: '${viewModel.projectsToured} of ${viewModel.projectCount}',
              label: 'projects toured',
            ),
          if (viewModel.tutorSessionCount > 0)
            _Stat(
              key: const ValueKey('tutor-sessions'),
              value: '${viewModel.tutorSessionsFinished} of '
                  '${viewModel.tutorSessionCount}',
              label: 'tutor sessions finished',
            ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, super.key});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        Text(label,
            style: textTheme.bodyMedium
                ?.copyWith(color: AppPalette.of(context).muted)),
      ],
    );
  }
}

class _LessonRow extends StatelessWidget {
  const _LessonRow({required this.row});

  final LessonProgressRow row;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final quiz = row.bestScore == null || row.questionCount == 0
        ? 'Quiz –'
        : 'Quiz ${row.bestScore}/${row.questionCount}';
    final attempts =
        row.attempts == 1 ? '1 attempt' : '${row.attempts} attempts';
    final completedAt = row.completedAt;
    return GlassPanel(
      inkKey: ValueKey('progress-${row.lesson.id}'),
      onTap: () => context.go(Routes.lesson(row.lesson.id)),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(row.lesson.title,
              style:
                  textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            'Sections ${row.sectionsRead}/${row.sectionCount} · $quiz · '
            '$attempts',
            style: textTheme.bodyMedium?.copyWith(color: palette.muted),
          ),
          if (completedAt != null) ...[
            const SizedBox(height: 4),
            Text('Completed ${relativeDay(completedAt, DateTime.now())}',
                style: textTheme.labelLarge),
          ],
        ],
      ),
    );
  }
}
