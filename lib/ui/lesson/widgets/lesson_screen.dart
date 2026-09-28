import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/lesson.dart';
import '../../../routing/routes.dart';
import '../../core/ui/code_example_card.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/section_view.dart';
import '../../core/ui/theme_picker.dart';
import '../view_models/lesson_viewmodel.dart';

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
            child: SectionView(
              section: section,
              code: section.code == null
                  ? null
                  : ListenableBuilder(
                      listenable: viewModel,
                      builder: (context, _) => CodeExampleCard(
                        sectionId: section.id,
                        code: section.code!,
                        isRevealed: viewModel.isRevealed(section.id),
                        initialPrediction: viewModel.predictionFor(section.id),
                        onPredictionChanged: (value) =>
                            viewModel.updatePrediction(section.id, value),
                        onReveal: () => viewModel.reveal(section.id),
                      ),
                    ),
            ),
          ),
        );
      },
    );
  }
}
