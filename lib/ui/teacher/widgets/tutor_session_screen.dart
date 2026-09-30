import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/teacher_notes.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/codey.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/settings_button.dart';
import '../view_models/tutor_session_viewmodel.dart';
import 'code_lines_view.dart';

/// Asks before starting over: a SnackBar with a "Start over" action, so an
/// accidental tap on the icon doesn't discard the session. A repeated tap
/// hides any toast already showing instead of queuing another behind it.
void _confirmStartOver(BuildContext context, TutorSessionViewModel viewModel) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      key: const ValueKey('start-over-confirm'),
      content: const Text(
        'Start this session over? Your answers so far will be cleared.',
      ),
      action: SnackBarAction(
        label: 'Start over',
        onPressed: viewModel.startOver,
      ),
    ),
  );
}

const double _bubbleRadius = 20;

/// Room left on the far side of a message, so the two voices line up on
/// opposite sides like a chat.
const double _otherSideInset = 48;
const double _teacherCodeySize = 40;

/// How long CODEy stays happy after a right answer.
const Duration _cheerLength = Duration(milliseconds: 1500);

/// A chat-style tutor session: the teacher's messages one at a time, the
/// learner's answers, and what the teacher says back.
class TutorSessionScreen extends StatelessWidget {
  const TutorSessionScreen({required this.viewModel, super.key});

  final TutorSessionViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) =>
                Text(viewModel.lesson?.title ?? 'Tutor session'),
          ),
          actions: [
            IconButton(
              key: const ValueKey('session-start-over'),
              tooltip: 'Start over',
              icon: const Icon(Icons.restart_alt),
              onPressed: () => _confirmStartOver(context, viewModel),
            ),
            const SettingsButton(),
          ],
        ),
        body: LoadStateView(
          command: viewModel.load,
          onRetry: viewModel.hasNoSession ? null : viewModel.load.execute,
          errorMessage: "This lesson doesn't have a tutor session yet.",
          builder: (context) => ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => _Conversation(viewModel: viewModel),
          ),
        ),
      );
}

/// Newest at the bottom. The list is reversed, so it stays at the latest
/// message without a scroll controller.
///
/// The newest teacher message (with the reaction just before it, after an
/// answer) sits in a live region, so screen readers announce it. It stays
/// at the same place in the list, so the region changes rather than being
/// replaced.
class _Conversation extends StatelessWidget {
  const _Conversation({required this.viewModel});

  final TutorSessionViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final transcript = viewModel.transcript;
    var newestStart = transcript.isEmpty ? 0 : transcript.length - 1;
    if (newestStart > 0 && transcript[newestStart - 1] is ReactionLine) {
      newestStart--;
    }
    final newest = transcript.sublist(newestStart);
    final earlier = transcript.sublist(0, newestStart);
    return ListView(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        _Actions(viewModel: viewModel),
        if (newest.isNotEmpty)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _TeacherCodey(correctAnswers: viewModel.correctAnswers),
              const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  container: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final entry in newest) _entry(entry),
                    ],
                  ),
                ),
              ),
            ],
          ),
        for (final entry in earlier.reversed) _entry(entry),
      ],
    );
  }

  Widget _entry(TranscriptEntry entry) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: _EntryView(entry: entry, viewModel: viewModel),
      );
}

class _EntryView extends StatelessWidget {
  const _EntryView({required this.entry, required this.viewModel});

  final TranscriptEntry entry;
  final TutorSessionViewModel viewModel;

  @override
  Widget build(BuildContext context) => switch (entry) {
        TeacherLine(:final step) =>
          _TeacherMessage(step: step, viewModel: viewModel),
        LearnerLine(:final text) => _LearnerMessage(text: text),
        ReactionLine(:final text, :final wasCorrect) =>
          _Reaction(text: text, wasCorrect: wasCorrect),
      };
}

class _TeacherMessage extends StatelessWidget {
  const _TeacherMessage({required this.step, required this.viewModel});

  final TutorStep step;
  final TutorSessionViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final step = this.step;
    final code = step is SayStep ? viewModel.codeFor(step) : null;
    final output = step is SayStep ? viewModel.outputFor(step) : null;
    final target = step is SayStep ? step.sectionId ?? step.showOutput : null;
    return Padding(
      padding: const EdgeInsets.only(right: _otherSideInset),
      child: GlassPanel(
        radius: _bubbleRadius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(step.text, style: textTheme.bodyLarge?.copyWith(height: 1.5)),
            if (code != null) ...[
              const SizedBox(height: 10),
              CodeLinesView(lines: code.lines, firstLineNumber: code.firstLine),
            ],
            if (output != null) ...[
              const SizedBox(height: 10),
              Text(
                'Output',
                style: textTheme.labelMedium?.copyWith(
                  color: palette.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              OutputView(text: output),
            ],
            if (target != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: ValueKey('open-in-lesson-${step.id}'),
                  onPressed: () => context.go(
                    Routes.lesson(
                      viewModel.lessonId,
                      sectionId: target,
                      jump: Routes.newJump(),
                    ),
                  ),
                  icon: const Icon(Icons.menu_book_outlined),
                  label: const Text('Open in the lesson'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LearnerMessage extends StatelessWidget {
  const _LearnerMessage({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: _otherSideInset),
      child: Align(
        alignment: Alignment.centerRight,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.chipBg,
            borderRadius: BorderRadius.circular(_bubbleRadius),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              text,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(color: palette.chipFg),
            ),
          ),
        ),
      ),
    );
  }
}

class _Reaction extends StatelessWidget {
  const _Reaction({required this.text, required this.wasCorrect});

  final String text;
  final bool wasCorrect;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: _otherSideInset),
      child: GlassPanel(
        radius: _bubbleRadius,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              wasCorrect ? Icons.check_circle : Icons.lightbulb_outline,
              color: wasCorrect ? palette.correct : palette.accent,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the learner can do now: Continue, pick a choice, or the end actions.
class _Actions extends StatelessWidget {
  const _Actions({required this.viewModel});

  final TutorSessionViewModel viewModel;

  @override
  Widget build(BuildContext context) => switch (viewModel.currentStep) {
        null => const SizedBox.shrink(),
        SayStep() => Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              key: const ValueKey('session-continue'),
              onPressed: viewModel.continueOn,
              child: const Text('Continue'),
            ),
          ),
        AskStep(:final choices) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, choice) in choices.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton(
                    key: ValueKey('session-choice-$index'),
                    onPressed: () => viewModel.choose(choice),
                    child: Text(choice.text),
                  ),
                ),
            ],
          ),
        EndStep() => _EndActions(viewModel: viewModel),
      };
}

class _EndActions extends StatelessWidget {
  const _EndActions({required this.viewModel});

  final TutorSessionViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final good =
        viewModel.offersFocusedGood ? viewModel.focusedGoodSection : null;
    final language = viewModel.focus;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          key: const ValueKey('session-take-quiz'),
          onPressed: () => context.go(Routes.quiz(viewModel.lessonId)),
          icon: const Icon(Icons.quiz_outlined),
          label: const Text('Take the quiz'),
        ),
        if (good != null && language != null)
          OutlinedButton.icon(
            key: const ValueKey('session-see-good'),
            onPressed: () => context.go(
              Routes.lesson(
                viewModel.lessonId,
                sectionId: good.id,
                jump: Routes.newJump(),
              ),
            ),
            icon: const Icon(Icons.code),
            label: Text('See it in ${language.label}'),
          ),
      ],
    );
  }
}

/// The teacher's CODEy: idle, and happy for [_cheerLength] each time
/// [correctAnswers] goes up. A wrong answer changes nothing.
class _TeacherCodey extends StatefulWidget {
  const _TeacherCodey({required this.correctAnswers});

  final int correctAnswers;

  @override
  State<_TeacherCodey> createState() => _TeacherCodeyState();
}

class _TeacherCodeyState extends State<_TeacherCodey> {
  Timer? _cheer;
  bool _isHappy = false;

  @override
  void didUpdateWidget(_TeacherCodey oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.correctAnswers > oldWidget.correctAnswers) {
      _cheer?.cancel();
      _isHappy = true;
      _cheer = Timer(_cheerLength, () => setState(() => _isHappy = false));
    } else if (widget.correctAnswers < oldWidget.correctAnswers) {
      // Started over.
      _cheer?.cancel();
      _isHappy = false;
    }
  }

  @override
  void dispose() {
    _cheer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Codey(
        key: const ValueKey('tutor-codey'),
        mood: _isHappy ? CodeyMood.happy : CodeyMood.idle,
        size: _teacherCodeySize,
      );
}
