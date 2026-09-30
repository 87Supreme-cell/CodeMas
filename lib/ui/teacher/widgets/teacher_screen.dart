import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/pill_chip.dart';
import '../../core/ui/reload_when_revisited.dart';
import '../../core/ui/tab_app_bar.dart';
import '../view_models/teacher_viewmodel.dart';
import 'help_sheet.dart';

/// The Teacher tab: what the offline teacher does, then one card per lesson
/// in the learner's language.
class TeacherScreen extends StatelessWidget {
  const TeacherScreen({required this.viewModel, super.key});

  final TeacherViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const TabAppBar(title: 'Teacher'),
        body: ReloadWhenRevisited(
          // A session finished just now shows as Finished.
          onRevisit: viewModel.load.execute,
          child: LoadStateView(
            command: viewModel.load,
            onRetry: viewModel.load.execute,
            builder: (context) => ListenableBuilder(
              listenable: viewModel,
              builder: (context, _) => _TeacherBody(viewModel: viewModel),
            ),
          ),
        ),
      );
}

class _TeacherBody extends StatelessWidget {
  const _TeacherBody({required this.viewModel});

  final TeacherViewModel viewModel;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          const _OfflineNote(),
          const SizedBox(height: 14),
          if (viewModel.lessons.isEmpty)
            GlassPanel(
              padding: const EdgeInsets.all(20),
              child: Text(
                'No ${viewModel.focus?.label ?? ''} lessons yet. '
                "They're on the way.",
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          for (final item in viewModel.lessons)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _LessonCard(item: item, viewModel: viewModel),
            ),
        ],
      );
}

class _OfflineNote extends StatelessWidget {
  const _OfflineNote();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return GlassPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PillChip(
            label: 'WORKS OFFLINE',
            foreground: palette.chipFg,
            background: palette.chipBg,
          ),
          const SizedBox(height: 12),
          Text(
            'A teacher for every lesson',
            style:
                textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'Hints, a line-by-line walkthrough and answers to common '
            'questions on any section, or a tutor session that talks you '
            'through the lesson. It works offline, from notes prepared for '
            'each lesson. To ask your own questions too, add an AI teacher '
            'in Settings.',
            style: textTheme.bodyMedium?.copyWith(color: palette.muted),
          ),
        ],
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({required this.item, required this.viewModel});

  final TeacherLesson item;
  final TeacherViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final lesson = item.lesson;
    return GlassPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  lesson.title,
                  style: textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (viewModel.isFinished(lesson.id))
                PillChip(
                  key: ValueKey('session-finished-${lesson.id}'),
                  label: 'Finished',
                  icon: Icons.check,
                  foreground: palette.chipFg,
                  background: palette.chipBg,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            lesson.summary,
            style: textTheme.bodyMedium?.copyWith(color: palette.muted),
          ),
          const SizedBox(height: 12),
          if (item.notes == null)
            Text(
              'Teacher notes coming soon',
              key: ValueKey('teacher-coming-soon-${lesson.id}'),
              style: textTheme.bodyMedium?.copyWith(color: palette.muted),
            )
          else ...[
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                key: ValueKey('start-session-${lesson.id}'),
                onPressed: () => context.go(Routes.tutorSession(lesson.id)),
                icon: const Icon(Icons.forum_outlined),
                label: const Text('Start a tutor session'),
              ),
            ),
            _BrowseHelp(
              lessonId: lesson.id,
              sections: viewModel.helpSections(item),
            ),
          ],
        ],
      ),
    );
  }
}

/// The lesson's sections, each opening the Ask-the-teacher sheet.
class _BrowseHelp extends StatelessWidget {
  const _BrowseHelp({required this.lessonId, required this.sections});

  final String lessonId;
  final List<SectionWithHelp> sections;

  @override
  Widget build(BuildContext context) => ExpansionTile(
        key: ValueKey('browse-help-$lessonId'),
        tilePadding: EdgeInsets.zero,
        shape: const Border(),
        collapsedShape: const Border(),
        title: const Text('Browse help'),
        children: [
          for (final (:section, :help) in sections)
            ListTile(
              key: ValueKey('help-${section.id}'),
              contentPadding: EdgeInsets.zero,
              title: Text(section.title),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showHelpSheet(context, section: section, help: help),
            ),
        ],
      );
}
