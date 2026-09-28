import 'dart:math' as math;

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
          actions: const [ThemePickerButton()],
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
  final Map<String, GlobalKey> _keys = {};

  GlobalKey _keyFor(String sectionId) =>
      _keys.putIfAbsent(sectionId, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    if (widget.initialSectionId case final target?) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollTo(target));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// The list builds lazily, so step down a screen at a time until the
  /// section has been built, then bring it into view.
  Future<void> _scrollTo(String sectionId) async {
    final key = _keyFor(sectionId);
    while (mounted &&
        key.currentContext == null &&
        _controller.hasClients &&
        _controller.position.extentAfter > 0) {
      final position = _controller.position;
      _controller.jumpTo(math.min(
        position.pixels + position.viewportDimension,
        position.maxScrollExtent,
      ));
      await WidgetsBinding.instance.endOfFrame;
    }
    final target = key.currentContext;
    if (mounted && target != null && target.mounted) {
      await Scrollable.ensureVisible(
        target,
        duration: _scrollDuration,
        alignment: 0.05,
      );
    }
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
    return ListView.builder(
      controller: _controller,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      itemCount: items.length,
      itemBuilder: (context, index) => items[index],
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
        child: SectionView(
          section: section,
          code: _codeCard(section, viewModel),
        ),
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
                  child: SectionView(
                    section: section,
                    code: _codeCard(section, viewModel),
                  ),
                ),
            ],
          ),
        ),
      );
}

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
