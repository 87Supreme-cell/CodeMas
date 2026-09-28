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

const Duration _scrollDuration = Duration(milliseconds: 300);

class LessonScreen extends StatelessWidget {
  const LessonScreen({
    required this.viewModel,
    this.initialSectionId,
    super.key,
  });

  final LessonViewModel viewModel;

  /// A section to scroll to once the lesson loads, e.g. from the Resume card.
  final String? initialSectionId;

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
          ),
        ),
      );
}

class _LessonBody extends StatefulWidget {
  const _LessonBody({required this.viewModel, this.initialSectionId});

  final LessonViewModel viewModel;
  final String? initialSectionId;

  @override
  State<_LessonBody> createState() => _LessonBodyState();
}

class _LessonBodyState extends State<_LessonBody> {
  final ScrollController _controller = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();
  final Map<String, GlobalKey> _keys = {};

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
    super.dispose();
  }

  /// go_router reuses this page when only `?section=` changes (for example
  /// the Teacher's "Open in the lesson" while the lesson is already open),
  /// so a new target arrives here rather than in [initState].
  @override
  void didUpdateWidget(_LessonBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    final target = widget.initialSectionId;
    if (target == null || target == oldWidget.initialSectionId) return;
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
  /// section has been built, then bring it into view. Gives up (and jumps
  /// back to the top) if the section never turns up, e.g. a stale link to
  /// a section that no longer exists.
  Future<void> _scrollTo(String sectionId) async {
    _isAutoScrolling = true;
    try {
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

  /// Saves the focused section nearest the top of the viewport as where to
  /// resume: the first one (in lesson order) that hasn't been fully
  /// scrolled past. Skipped while [_scrollTo] is driving the scroll itself,
  /// so a section it merely steps through along the way is never recorded.
  void _recordCurrentPosition() {
    if (_isAutoScrolling || !mounted) return;
    final viewport = _viewportKey.currentContext?.findRenderObject();
    if (viewport is! RenderBox || !viewport.attached) return;

    final viewModel = widget.viewModel;
    final sections = [
      ...viewModel.leadingSections,
      ...viewModel.trailingSections
    ];
    for (final section in sections) {
      final sectionContext = _keys[section.id]?.currentContext;
      final sectionBox = sectionContext?.findRenderObject();
      if (sectionBox is! RenderBox || !sectionBox.attached) continue;
      final top = sectionBox.localToGlobal(Offset.zero, ancestor: viewport).dy;
      if (top + sectionBox.size.height > 0) {
        viewModel.recordPosition(section.id);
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
        _OtherLanguages(sections: others, viewModel: viewModel),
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
/// viewed once built on screen; code sections once their output is revealed.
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
    if (section.kind != SectionKind.code) {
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
  const _OtherLanguages({required this.sections, required this.viewModel});

  final List<Section> sections;
  final LessonViewModel viewModel;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: GlassPanel(
          padding: EdgeInsets.zero,
          child: ExpansionTile(
            key: const ValueKey('other-languages'),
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
          AskTeacherButton(section: section, help: help),
      ],
    );

Widget? _codeCard(Section section, LessonViewModel viewModel) {
  final code = section.code;
  if (code == null) return null;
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
