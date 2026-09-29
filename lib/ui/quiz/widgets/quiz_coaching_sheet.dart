import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/teacher_notes.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_palette.dart';
import '../view_models/quiz_viewmodel.dart';

/// Opens the lesson at [sectionId] on top of the quiz, so Back returns to
/// the quiz with its answers kept. Carries a fresh jump marker, so rereading
/// the same section twice scrolls to it again both times.
void rereadSection(BuildContext context, String lessonId, String sectionId) {
  context.push(
    Routes.lesson(lessonId, sectionId: sectionId, jump: Routes.newJump()),
  );
}

/// Why a wrong choice was tempting, and a way back to the part of the
/// lesson that explains it.
class TemptingNote extends StatelessWidget {
  const TemptingNote({
    required this.coaching,
    required this.sectionTitle,
    required this.onReread,
    super.key,
  });

  final ChoiceCoaching coaching;

  /// The reread section's title, when the lesson has it.
  final String? sectionTitle;
  final VoidCallback onReread;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final title = sectionTitle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Why that was tempting',
          style: textTheme.labelMedium?.copyWith(
            color: palette.muted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          coaching.tempting,
          style: textTheme.bodyMedium?.copyWith(height: 1.5),
        ),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: ValueKey('reread-${coaching.choiceId}'),
            onPressed: onReread,
            icon: const Icon(Icons.menu_book_outlined),
            label: Text(
              title == null ? 'Reread this part' : 'Reread this part: $title',
            ),
          ),
        ),
      ],
    );
  }
}

/// Opens the teacher's coaching for every wrong choice of the current
/// question.
Future<void> showQuizCoaching(BuildContext context, QuizViewModel viewModel) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => _CoachingSheet(
        viewModel: viewModel,
        onReread: (sectionId) {
          Navigator.of(sheetContext).pop();
          rereadSection(context, viewModel.lessonId, sectionId);
        },
      ),
    );

class _CoachingSheet extends StatelessWidget {
  const _CoachingSheet({required this.viewModel, required this.onReread});

  final QuizViewModel viewModel;
  final ValueChanged<String> onReread;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      key: const ValueKey('quiz-coaching-sheet'),
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        Semantics(
          header: true,
          child: Text(
            'Ask the teacher',
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Why each wrong answer can look right',
          style: textTheme.bodyMedium?.copyWith(color: palette.muted),
        ),
        for (final entry in viewModel.currentCoaching)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  entry.choice.text,
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                TemptingNote(
                  coaching: entry.coaching,
                  sectionTitle: viewModel.sectionTitle(entry.coaching.reread),
                  onReread: () => onReread(entry.coaching.reread),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
