import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/lesson.dart';
import '../../../routing/routes.dart';
import '../../core/ui/code_example_card.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/section_view.dart';
import '../../core/ui/settings_button.dart';
import '../../teacher/widgets/help_sheet.dart';
import '../view_models/lesson_viewmodel.dart';
import 'find_mistake_card.dart';

const Duration _scrollDuration = Duration(milliseconds: 300);
const Duration _expandDuration = Duration(milliseconds: 200);

class LessonScreen extends StatelessWidget {
  const LessonScreen({
    required this.viewModel,
    this.initialSectionId,
    this.initialJump,
    super.key,
  });

  final LessonViewModel viewModel;

  /// A section to scroll to once the lesson loads, e.g. from the Resume card.
  final String? initialSectionId;

  /// Changes on every "open this section" navigation that should scroll
  /// even if [initialSectionId] doesn't (see `Routes.lesson`'s `jump`
  /// parameter), so re-opening the same section from the Teacher or the
  /// quiz scrolls to it again after the learner has scrolled away.
  final String? initialJump;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => Text(viewModel.lesson?.title ?? ''),
          ),
          actions: const [SettingsButton()],
        ),
        body: LoadStateView(
          command: viewModel.load,
          onRetry: viewModel.load.execute,
          builder: (context) => _LessonBody(
            viewModel: viewModel,
            initialSectionId: initialSectionId,
            initialJump: initialJump,
          ),
        ),
      );
}

class _LessonBody extends StatefulWidget {
  const _LessonBody({
    required this.viewModel,
    this.initialSectionId,
    this.initialJump,
  });

  final LessonViewModel viewModel;
  final String? initialSectionId;
  final String? initialJump;

  @override
  State<_LessonBody> createState() => _LessonBodyState();
}

class _LessonBodyState extends State<_LessonBody> {
  final ScrollController _controller = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();
  final Map<String, GlobalKey> _keys = {};
  final GlobalKey _otherLanguagesKey = GlobalKey();

  /// Opens the "See it in other languages" fold when a link names one of
  /// the sections inside it.
  final ExpansibleController _otherLanguages = ExpansibleController();

  /// Set for the whole of [_scrollTo], so the scroll notifications it
  /// generates (and any section it builds along the way) never record a
  /// position; only the final, settled position does.
  bool _isAutoScrolling = false;

  GlobalKey _keyFor(String sectionId) =>
      _keys.putIfAbsent(sectionId, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _afterFirstFrame());
  }

  @override
  void dispose() {
    _controller.dispose();
    _otherLanguages.dispose();
    super.dispose();
  }

  /// go_router reuses this page when only `?section=` changes (for example
  /// the Teacher's "Open in the lesson" while the lesson is already open),
  /// so a new target arrives here rather than in [initState].
  @override
  void didUpdateWidget(_LessonBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    final target = widget.initialSectionId;
    if (target == null) return;
    final sameRequest = target == oldWidget.initialSectionId &&
        widget.initialJump == oldWidget.initialJump;
    if (sameRequest) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _scrollTo(target);
      _recordCurrentPosition();
    });
  }

  Future<void> _afterFirstFrame() async {
    if (widget.initialSectionId case final target?) {
      await _scrollTo(target);
    }
    _recordCurrentPosition();
  }

  /// The list builds lazily, so step down a screen at a time until the
  /// section has been built, then bring it into view. A section folded
  /// under the other languages opens the fold first. Gives up (and jumps
  /// back to the top) if the section never turns up, e.g. a stale link to
  /// a section that no longer exists.
  Future<void> _scrollTo(String sectionId) async {
    _isAutoScrolling = true;
    try {
      final isFolded =
          widget.viewModel.otherLanguageSections.any((s) => s.id == sectionId);
      if (isFolded) await _openOtherLanguages();
      final key = _keyFor(sectionId);
      final maxSteps = _itemCount;
      var steps = 0;
      while (mounted &&
          key.currentContext == null &&
          _controller.hasClients &&
          _controller.position.extentAfter > 0 &&
          steps < maxSteps) {
        final position = _controller.position;
        final next = math.min(
          position.pixels + position.viewportDimension,
          position.maxScrollExtent,
        );
        if (next == position.pixels) break;
        _controller.jumpTo(next);
        steps++;
        await WidgetsBinding.instance.endOfFrame;
      }
      final target = mounted ? key.currentContext : null;
      if (target != null && target.mounted) {
        await Scrollable.ensureVisible(
          target,
          duration: _scrollDuration,
          alignment: 0,
        );
      } else if (mounted && _controller.hasClients) {
        _controller.jumpTo(0);
      }
    } finally {
      _isAutoScrolling = false;
    }
  }

  /// Expands the fold. If it's already built it animates open, so wait for
  /// that to finish (and lay out) before measuring where its sections are;
  /// if it hasn't been built yet it will be built already open.
  Future<void> _openOtherLanguages() async {
    if (_otherLanguages.isExpanded) return;
    final isBuilt = _otherLanguagesKey.currentContext != null;
    _otherLanguages.expand();
    if (!isBuilt) return;
    await Future<void>.delayed(_expandDuration);
    await WidgetsBinding.instance.endOfFrame;
  }

  /// Saves the focused section nearest the top of the viewport as where to
  /// resume: the first one (in lesson order) that hasn't been fully
  /// scrolled past. The folded other languages stand in for the example
  /// they follow, since only focused sections become resume points.
  /// Skipped while [_scrollTo] is driving the scroll itself, so a section
  /// it merely steps through along the way is never recorded.
  void _recordCurrentPosition() {
    if (_isAutoScrolling || !mounted) return;
    final viewport = _viewportKey.currentContext?.findRenderObject();
    if (viewport is! RenderBox || !viewport.attached) return;

    final viewModel = widget.viewModel;
    final leading = viewModel.leadingSections;
    final hasOtherLanguages =
        leading.isNotEmpty && viewModel.otherLanguageSections.isNotEmpty;
    final candidates = <(String, GlobalKey?)>[
      for (final section in leading) (section.id, _keys[section.id]),
      if (hasOtherLanguages) (leading.last.id, _otherLanguagesKey),
      for (final section in viewModel.trailingSections)
        (section.id, _keys[section.id]),
    ];
    for (final (sectionId, key) in candidates) {
      final box = key?.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached) continue;
      final top = box.localToGlobal(Offset.zero, ancestor: viewport).dy;
      if (top + box.size.height > 0) {
        viewModel.recordPosition(sectionId);
        return;
      }
    }
  }

  int get _itemCount {
    final viewModel = widget.viewModel;
    final hasOtherLanguages = viewModel.otherLanguageSections.isNotEmpty;
    return viewModel.leadingSections.length +
        (hasOtherLanguages ? 1 : 0) +
        viewModel.trailingSections.length +
        1; // the "Take the quiz" button
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    final lesson = viewModel.lesson!;
    final others = viewModel.otherLanguageSections;
    final items = <Widget>[
      for (final section in viewModel.leadingSections)
        _SectionPanel(
          key: _keyFor(section.id),
          section: section,
          viewModel: viewModel,
        ),
      if (others.isNotEmpty)
        _OtherLanguages(
          key: _otherLanguagesKey,
          sections: others,
          viewModel: viewModel,
          controller: _otherLanguages,
          keyFor: _keyFor,
        ),
      for (final section in viewModel.trailingSections)
        _SectionPanel(
          key: _keyFor(section.id),
          section: section,
          viewModel: viewModel,
        ),
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: FilledButton.icon(
          key: const ValueKey('start-quiz'),
          onPressed: () => context.go(Routes.quiz(lesson.id)),
          icon: const Icon(Icons.quiz_outlined),
          label: const Text('Take the quiz'),
        ),
      ),
    ];
    return NotificationListener<ScrollEndNotification>(
      onNotification: (notification) {
        _recordCurrentPosition();
        return false;
      },
      child: ListView.builder(
        key: _viewportKey,
        controller: _controller,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        itemCount: items.length,
        itemBuilder: (context, index) => items[index],
      ),
    );
  }
}

/// A section in its own glass panel. Text and checklist sections count as
/// viewed once built on screen; code sections once their output is revealed,
/// and find-the-mistake rounds once a line is tapped.
class _SectionPanel extends StatelessWidget {
  const _SectionPanel({
    required this.section,
    required this.viewModel,
    super.key,
  });

  final Section section;
  final LessonViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    if (section.code == null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => viewModel.markSectionViewed(section.id),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassPanel(
        child: _sectionWithHelp(section, viewModel),
      ),
    );
  }
}

/// The folded good versions in languages other than the chosen one.
class _OtherLanguages extends StatelessWidget {
  const _OtherLanguages({
    required this.sections,
    required this.viewModel,
    required this.controller,
    required this.keyFor,
    super.key,
  });

  final List<Section> sections;
  final LessonViewModel viewModel;
  final ExpansibleController controller;

  /// Keys each folded section like the focused ones, so a link can find it.
  final GlobalKey Function(String sectionId) keyFor;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: GlassPanel(
          padding: EdgeInsets.zero,
          child: ExpansionTile(
            key: const ValueKey('other-languages'),
            controller: controller,
            expansionAnimationStyle:
                const AnimationStyle(duration: _expandDuration),
            shape: const Border(),
            collapsedShape: const Border(),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            title: Text('See it in other languages (${sections.length})'),
            subtitle: Text(
              sections.map((s) => s.code!.language.label).join(' · '),
            ),
            children: [
              for (final section in sections)
                Padding(
                  key: keyFor(section.id),
                  padding: const EdgeInsets.only(top: 12),
                  child: _sectionWithHelp(section, viewModel),
                ),
            ],
          ),
        ),
      );
}

/// A section, then "Ask the teacher" when the lesson has help for it.
Widget _sectionWithHelp(Section section, LessonViewModel viewModel) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionView(section: section, code: _codeCard(section, viewModel)),
        if (viewModel.helpFor(section.id) case final help?)
          AskTeacherButton(
            section: section,
            help: help,
            createAsk: viewModel.askFor(section),
          ),
      ],
    );

Widget? _codeCard(Section section, LessonViewModel viewModel) {
  final code = section.code;
  if (code == null) return null;
  if (section.mistake case final mistake?) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) => FindMistakeCard(
        sectionId: section.id,
        code: code,
        mistake: mistake,
        round: viewModel.roundFor(section),
        onTapLine: (line) => viewModel.tapLine(section, line),
      ),
    );
  }
  return ListenableBuilder(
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
  );
}
