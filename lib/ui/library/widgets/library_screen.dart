import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/tab_app_bar.dart';
import '../view_models/library_viewmodel.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({required this.viewModel, super.key});

  final LibraryViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const TabAppBar(title: 'Library'),
        body: LoadStateView(
          command: viewModel.load,
          onRetry: viewModel.load.execute,
          builder: (context) => ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => _LibraryBody(viewModel: viewModel),
          ),
        ),
      );
}

class _LibraryBody extends StatelessWidget {
  const _LibraryBody({required this.viewModel});

  final LibraryViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    if (viewModel.guides.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          GlassPanel(
            padding: const EdgeInsets.all(20),
            child: Text(
              'No ${viewModel.focus?.label ?? ''} guides yet. '
              "They're on the way.",
              style: textTheme.bodyLarge,
            ),
          ),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      itemCount: viewModel.guides.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final guide = viewModel.guides[index];
        return GlassPanel(
          inkKey: ValueKey('guide-card-${guide.id}'),
          onTap: () => context.go(Routes.guide(guide.id)),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                guide.title,
                style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                guide.summary,
                style: textTheme.bodyMedium?.copyWith(color: palette.muted),
              ),
            ],
          ),
        );
      },
    );
  }
}
