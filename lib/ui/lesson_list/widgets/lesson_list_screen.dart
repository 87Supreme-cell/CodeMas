import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/pill_chip.dart';
import '../../core/ui/reload_when_revisited.dart';
import '../../core/ui/tab_app_bar.dart';
import '../view_models/lesson_list_viewmodel.dart';

class LessonListScreen extends StatelessWidget {
  const LessonListScreen({required this.viewModel, super.key});

  final LessonListViewModel viewModel;

  // Reloads when a lesson opened from here closes, to show new progress.
  @override
  Widget build(BuildContext context) => ReloadWhenRevisited(
        onRevisit: viewModel.load.execute,
        child: Scaffold(
          appBar: TabAppBar(
            title: 'Learn',
            onSettingsReturn: viewModel.load.execute,
          ),
          body: LoadStateView(
            command: viewModel.load,
            onRetry: viewModel.load.execute,
            builder: (context) => ListenableBuilder(
              listenable: viewModel,
              builder: (context, _) {
                if (viewModel.items.isEmpty) {
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    children: [
                      GlassPanel(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'No ${viewModel.focus?.label ?? ''} lessons yet',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              "They're on the way. Meanwhile, try the Library, "
                              'or pick another language.',
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: () => context.go(Routes.home),
                              child: const Text('Pick another language'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  itemCount: viewModel.items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (context, index) => _LessonCard(
                    item: viewModel.items[index],
                    number: index + 1,
                  ),
                );
              },
            ),
          ),
        ),
      );
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({required this.item, required this.number});

  final LessonListItem item;
  final int number;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final (:lesson, :progress) = item;
    final status = progress.isCompleted
        ? 'Completed'
        : progress.sectionsViewed.isEmpty
            ? 'Not started'
            : 'In progress';

    return GlassPanel(
      inkKey: ValueKey('lesson-card-${lesson.id}'),
      onTap: () => context.go(Routes.lesson(lesson.id)),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PillChip(
            label: 'LESSON $number',
            foreground: palette.chipFg,
            background: palette.chipBg,
          ),
          const SizedBox(height: 12),
          Text(
            lesson.title,
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            lesson.summary,
            style: textTheme.bodyMedium?.copyWith(color: palette.muted),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(
                progress.isCompleted
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
                size: 18,
                color: palette.accent,
              ),
              const SizedBox(width: 6),
              Text(status, style: textTheme.labelLarge),
            ],
          ),
        ],
      ),
    );
  }
}
