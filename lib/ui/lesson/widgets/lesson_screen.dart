import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/lesson.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/theme_picker.dart';
import '../view_models/lesson_viewmodel.dart';
import 'code_example_card.dart';

class LessonScreen extends StatelessWidget {
  const LessonScreen({required this.viewModel, super.key});

  final LessonViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => Text(viewModel.lesson?.title ?? ''),
          ),
          actions: const [ThemePickerButton()],
        ),
        body: LoadStateView(
          command: viewModel.load,
          onRetry: viewModel.load.execute,
          builder: (context) => _LessonBody(viewModel: viewModel),
        ),
      );
}

class _LessonBody extends StatelessWidget {
  const _LessonBody({required this.viewModel});

  final LessonViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final lesson = viewModel.lesson!;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      itemCount: lesson.sections.length + 1,
      itemBuilder: (context, index) {
        if (index == lesson.sections.length) {
          return Padding(
            padding: const EdgeInsets.only(top: 4),
            child: FilledButton.icon(
              key: const ValueKey('start-quiz'),
              onPressed: () => context.push(Routes.quiz(lesson.id)),
              icon: const Icon(Icons.quiz_outlined),
              label: const Text('Take the quiz'),
            ),
          );
        }
        final section = lesson.sections[index];
        // Text and checklist sections count as viewed once they are built
        // on screen; code sections count once their output is revealed.
        if (section.kind != SectionKind.code) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => viewModel.markSectionViewed.execute(section.id),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: GlassPanel(
            child: _SectionView(section: section, viewModel: viewModel),
          ),
        );
      },
    );
  }
}

class _SectionView extends StatelessWidget {
  const _SectionView({required this.section, required this.viewModel});

  final Section section;
  final LessonViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            section.title,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 8),
        for (final paragraph in section.body.split('\n\n'))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              paragraph,
              style: textTheme.bodyLarge?.copyWith(height: 1.5),
            ),
          ),
        if (section.items case final items?)
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check, size: 20, color: palette.accent),
                  const SizedBox(width: 10),
                  Expanded(child: Text(item, style: textTheme.bodyMedium)),
                ],
              ),
            ),
        if (section.code case final code?)
          ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => CodeExampleCard(
              sectionId: section.id,
              code: code,
              isRevealed: viewModel.isRevealed(section.id),
              initialPrediction: viewModel.predictionFor(section.id),
              onPredictionChanged: (value) =>
                  viewModel.updatePrediction(section.id, value),
              onReveal: () => viewModel.reveal(section.id),
            ),
          ),
      ],
    );
  }
}
