import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';
import '../../core/ui/load_state_view.dart';
import '../view_models/lesson_list_viewmodel.dart';

class LessonListScreen extends StatelessWidget {
  const LessonListScreen({required this.viewModel, super.key});

  final LessonListViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Reading Good Code')),
        body: LoadStateView(
          command: viewModel.load,
          onRetry: viewModel.load.execute,
          builder: (context) => ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: viewModel.items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) =>
                  _LessonCard(item: viewModel.items[index], number: index + 1),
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
    final theme = Theme.of(context);
    final (:lesson, :progress) = item;
    final status = progress.isCompleted
        ? 'Completed'
        : progress.sectionsViewed.isEmpty
            ? 'Not started'
            : 'In progress';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('lesson-card-${lesson.id}'),
        onTap: () => context.push(Routes.lesson(lesson.id)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Lesson $number', style: theme.textTheme.labelMedium),
              const SizedBox(height: 4),
              Text(lesson.title, style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(lesson.summary, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    progress.isCompleted
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(status, style: theme.textTheme.labelLarge),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
