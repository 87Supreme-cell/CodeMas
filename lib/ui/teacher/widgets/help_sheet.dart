import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/ai_teacher/grounding.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/teacher_notes.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/codey.dart';
import '../view_models/ask_viewmodel.dart';
import '../view_models/help_gate.dart';
import '../view_models/help_sheet_viewmodel.dart';
import 'ask_panel.dart';
import 'code_lines_view.dart';

const double _sheetHeightFactor = 0.85;
const double _headerCodeySize = 40;

/// Opens the Ask-the-teacher sheet for [section]. Closing it leaves the
/// screen underneath exactly where it was. A tour stop passes [gate] (the
/// help budget and spoiler rule) and [onCite] (a citation jumps to a stop
/// instead of opening a lesson).
Future<void> showHelpSheet(
  BuildContext context, {
  required Section section,
  required SectionHelp help,
  AskViewModel Function()? createAsk,
  HelpGate? gate,
  ValueChanged<CitationTarget>? onCite,
}) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: _sheetHeightFactor,
        child: HelpSheet(
          section: section,
          help: help,
          createAsk: createAsk,
          gate: gate,
          onCite: onCite,
        ),
      ),
    );

/// "Ask the teacher" under a section that has teacher notes.
class AskTeacherButton extends StatelessWidget {
  const AskTeacherButton({
    required this.section,
    required this.help,
    this.createAsk,
    super.key,
  });

  final Section section;
  final SectionHelp help;
  final AskViewModel Function()? createAsk;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          key: ValueKey('ask-teacher-${section.id}'),
          onPressed: () => showHelpSheet(
            context,
            section: section,
            help: help,
            createAsk: createAsk,
          ),
          icon: const Icon(Icons.forum_outlined),
          label: const Text('Ask the teacher'),
        ),
      );
}

/// Hints, a walkthrough, common mistakes and learner questions for one
/// section. Owns its view model for as long as the sheet is open.
class HelpSheet extends StatefulWidget {
  const HelpSheet({
    required this.section,
    required this.help,
    this.createAsk,
    this.gate,
    this.onCite,
    super.key,
  });

  final Section section;
  final SectionHelp help;
  final AskViewModel Function()? createAsk;
  final HelpGate? gate;

  /// Replaces opening a lesson or guide when a citation is tapped.
  final ValueChanged<CitationTarget>? onCite;

  @override
  State<HelpSheet> createState() => _HelpSheetState();
}

class _HelpSheetState extends State<HelpSheet> {
  late final HelpSheetViewModel _viewModel = HelpSheetViewModel(
    section: widget.section,
    help: widget.help,
    gate: widget.gate,
  );
  late final AskViewModel? _ask = widget.createAsk?.call();
  late final Listenable _changes = Listenable.merge([
    _viewModel,
    if (widget.gate case final gate?) gate,
  ]);

  @override
  void dispose() {
    _viewModel.dispose();
    _ask?.dispose();
    super.dispose();
  }

  /// Closes the sheet, then opens what the answer cited.
  void _openCitation(CitationTarget target) {
    if (widget.onCite case final onCite?) {
      Navigator.of(context).pop();
      onCite(target);
      return;
    }
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    if (target.lessonId case final lessonId?) {
      router.go(Routes.lesson(lessonId,
          sectionId: target.id, jump: Routes.newJump()));
    } else if (target.guideId case final guideId?) {
      router.go(Routes.guide(guideId));
    }
  }

  void _openSettings() {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push(Routes.settings);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _changes,
        builder: (context, _) {
          final help = _viewModel.help;
          final isLimited = _viewModel.isLimited;
          return ListView(
            key: const ValueKey('help-sheet'),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              _SheetHeader(sectionTitle: _viewModel.section.title),
              if (widget.gate case final gate? when isLimited)
                _BudgetBanner(gate: gate),
              if (help.hints.isNotEmpty) _HintsPart(viewModel: _viewModel),
              if (!isLimited && _viewModel.hasWalkthrough)
                _WalkthroughPart(viewModel: _viewModel),
              if (!isLimited && help.mistakes.isNotEmpty)
                _ExpandableList(
                  title: 'Common mistakes',
                  entries: [
                    for (final mistake in help.mistakes)
                      (mistake.mistake, mistake.why),
                  ],
                ),
              if (!isLimited && help.questions.isNotEmpty)
                _ExpandableList(
                  title: 'Questions learners ask',
                  entries: [
                    for (final question in help.questions)
                      (question.question, question.answer),
                  ],
                ),
              if (_ask case final ask?) ...[
                const Divider(height: 32),
                AskPanel(
                  viewModel: ask,
                  onCite: _openCitation,
                  onOpenSettings: _openSettings,
                ),
              ],
            ],
          );
        },
      );
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.sectionTitle});

  final String sectionTitle;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        const Codey(mood: CodeyMood.idle, size: _headerCodeySize),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Ask the teacher',
                  style: textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                sectionTitle,
                style: textTheme.bodyMedium?.copyWith(color: palette.muted),
              ),
            ],
          ),
        ),
        IconButton(
          key: const ValueKey('close-help'),
          tooltip: 'Close',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _PartTitle extends StatelessWidget {
  const _PartTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      );
}

class _HintsPart extends StatelessWidget {
  const _HintsPart({required this.viewModel});

  final HelpSheetViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textStyle =
        Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _PartTitle('Hints'),
        for (final (index, hint) in viewModel.visibleHints.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lightbulb_outline, size: 20, color: palette.accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(hint,
                      key: ValueKey('hint-$index'), style: textStyle),
                ),
              ],
            ),
          ),
        if (viewModel.hasMoreHints)
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              key: const ValueKey('show-hint'),
              onPressed:
                  viewModel.canShowHint ? viewModel.showAnotherHint : null,
              child: Text(viewModel.visibleHints.isEmpty
                  ? 'Show a hint'
                  : 'Show another hint'),
            ),
          ),
      ],
    );
  }
}

class _WalkthroughPart extends StatelessWidget {
  const _WalkthroughPart({required this.viewModel});

  final HelpSheetViewModel viewModel;

  String _linesLabel(LineRange lines) => lines.start == lines.end
      ? 'line ${lines.start}'
      : 'lines ${lines.start} to ${lines.end}';

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final step = viewModel.currentWalkthrough!;
    final total = viewModel.help.walkthrough.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _PartTitle('Walk me through it'),
        CodeLinesView(lines: viewModel.sourceLines, highlight: step.lines),
        const SizedBox(height: 10),
        Text(
          'Step ${viewModel.walkthroughIndex + 1} of $total, '
          '${_linesLabel(step.lines)}',
          key: const ValueKey('walkthrough-position'),
          style: textTheme.labelMedium?.copyWith(color: palette.muted),
        ),
        const SizedBox(height: 4),
        Text(step.text, style: textTheme.bodyMedium?.copyWith(height: 1.5)),
        const SizedBox(height: 8),
        Row(
          children: [
            OutlinedButton(
              key: const ValueKey('walkthrough-back'),
              onPressed:
                  viewModel.canGoBack ? viewModel.previousWalkthrough : null,
              child: const Text('Back'),
            ),
            const SizedBox(width: 8),
            FilledButton(
              key: const ValueKey('walkthrough-next'),
              onPressed:
                  viewModel.canGoForward ? viewModel.nextWalkthrough : null,
              child: const Text('Next'),
            ),
          ],
        ),
      ],
    );
  }
}

/// A titled list of rows that open to show more, e.g. question and answer.
class _ExpandableList extends StatelessWidget {
  const _ExpandableList({required this.title, required this.entries});

  final String title;
  final List<(String, String)> entries;

  @override
  Widget build(BuildContext context) {
    final bodyStyle =
        Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PartTitle(title),
        for (final (heading, body) in entries)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            shape: const Border(),
            collapsedShape: const Border(),
            expandedAlignment: Alignment.centerLeft,
            childrenPadding: const EdgeInsets.only(bottom: 12),
            title: Text(heading),
            children: [Text(body, style: bodyStyle)],
          ),
      ],
    );
  }
}

/// How much help is left on an unanswered tour stop, or when it comes
/// back. Ticks every second, so a refill and the countdown show untouched.
class _BudgetBanner extends StatefulWidget {
  const _BudgetBanner({required this.gate});

  final HelpGate gate;

  @override
  State<_BudgetBanner> createState() => _BudgetBannerState();
}

class _BudgetBannerState extends State<_BudgetBanner> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => widget.gate.refresh(),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gate = widget.gate;
    final refillIn = gate.refillIn;
    final text = gate.isLocked && refillIn != null
        ? 'Help refills in ${countdownText(refillIn)}'
        : 'Help left: ${gate.usesLeft} of ${gate.maxUses}. Each hint or '
            'question uses one until you answer.';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        key: const ValueKey('help-budget'),
        children: [
          Icon(
            gate.isLocked ? Icons.lock_outline : Icons.timelapse,
            size: 20,
            color: AppPalette.of(context).accent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
