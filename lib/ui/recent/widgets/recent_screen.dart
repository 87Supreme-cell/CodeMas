import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';
import '../../../utils/relative_day.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../view_models/recent_viewmodel.dart';

class RecentScreen extends StatelessWidget {
  const RecentScreen({required this.viewModel, super.key});

  final RecentViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Recent lessons'),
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
            builder: (context, _) => viewModel.items.isEmpty
                ? const _NoRecent()
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    itemCount: viewModel.items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) =>
                        _RecentRow(item: viewModel.items[index]),
                  ),
          ),
        ),
      );
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({required this.item});

  final RecentItem item;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final (:placed, :openedAt, :isDone) = item;
    final where = isDone
        ? 'Done'
        : 'Section ${placed.sectionNumber} of ${placed.sectionCount}';
    return GlassPanel(
      inkKey: ValueKey('recent-${placed.lesson.id}'),
      onTap: () => context.go(
        Routes.lesson(placed.lesson.id, sectionId: placed.sectionId),
      ),
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  placed.lesson.title,
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '$where · ${relativeDay(openedAt, DateTime.now())}',
                  style: textTheme.bodyMedium?.copyWith(color: palette.muted),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: palette.muted),
        ],
      ),
    );
  }
}

class _NoRecent extends StatelessWidget {
  const _NoRecent();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('No recent lessons yet', style: textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Open a lesson and it will show up here.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: palette.muted),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey('recent-choose-language'),
              onPressed: () => context.go(Routes.home),
              child: const Text('Choose a language'),
            ),
          ],
        ),
      ),
    );
  }
}
