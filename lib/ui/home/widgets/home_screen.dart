import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/resume_placement.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/card_grid.dart';
import '../../core/ui/finish_line_bar.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/pill_chip.dart';
import '../../core/ui/settings_button.dart';
import '../view_models/home_viewmodel.dart';
import 'shortcut_tiles.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({required this.viewModel, super.key});

  final HomeViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('CodeMas'),
          actions: [SettingsButton(onReturn: viewModel.load.execute)],
        ),
        body: LoadStateView(
          command: viewModel.load,
          onRetry: viewModel.load.execute,
          builder: (context) => ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => _HomeBody(viewModel: viewModel),
          ),
        ),
      );
}

class _HomeBody extends StatefulWidget {
  const _HomeBody({required this.viewModel});

  final HomeViewModel viewModel;

  @override
  State<_HomeBody> createState() => _HomeBodyState();
}

class _HomeBodyState extends State<_HomeBody> {
  final _languagesKey = GlobalKey();

  void _showLanguages() {
    final target = _languagesKey.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _Hero(languageCount: widget.viewModel.languages.length),
        const SizedBox(height: 20),
        if (widget.viewModel.resume case final resume?) ...[
          _ResumeCard(
              resume: resume, focusLabel: widget.viewModel.focus?.label),
          const SizedBox(height: 14),
        ],
        ShortcutTiles(
          recentCount: widget.viewModel.recentCount,
          progress: widget.viewModel.progress,
          hasLanguage: widget.viewModel.focus != null,
          onShowLanguages: _showLanguages,
          onReturn: widget.viewModel.load.execute,
        ),
        if (widget.viewModel.finishLine case final line?) ...[
          const SizedBox(height: 10),
          FinishLineBar(
            isCompact: true,
            key: const ValueKey('home-finish-line'),
            stepsDone: line.stepsDone,
            stepCount: line.stepCount,
          ),
        ],
        const SizedBox(height: 32),
        Semantics(
          key: _languagesKey,
          header: true,
          child: Text(
            'What do you want to learn?',
            style:
                textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Pick a language. You can change it any time.',
          style: textTheme.bodyMedium?.copyWith(color: palette.muted),
        ),
        const SizedBox(height: 16),
        CardGrid(
          children: [
            for (final item in widget.viewModel.languages)
              _LanguageCard(
                item: item,
                isChosen: item.profile.language == widget.viewModel.focus,
              ),
          ],
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.languageCount});

  final int languageCount;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Learn to read code the way reviewers do.',
            style:
                textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Each lesson shows a bad and a good version of the same task. '
          'Predict what the code prints, reveal the answer, then check '
          'yourself with a short quiz, in '
          '${languageCount == 1 ? '1 language' : '$languageCount languages'}.',
          style: textTheme.bodyLarge?.copyWith(color: palette.muted),
        ),
      ],
    );
  }
}

class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.resume, required this.focusLabel});

  final PlacedResume resume;
  final String? focusLabel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final where = 'section ${resume.sectionNumber} of ${resume.sectionCount}';
    return GlassPanel(
      inkKey: const ValueKey('resume-card'),
      onTap: () => context.go(
        Routes.lesson(resume.lesson.id, sectionId: resume.sectionId),
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PillChip(
                  label: 'RESUME',
                  foreground: palette.chipFg,
                  background: palette.chipBg,
                ),
                const SizedBox(height: 10),
                Text(
                  resume.lesson.title,
                  style: textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  focusLabel == null ? where : '$focusLabel · $where',
                  style: textTheme.bodyMedium?.copyWith(color: palette.muted),
                ),
              ],
            ),
          ),
          Icon(Icons.play_circle_fill, size: 40, color: palette.accent),
        ],
      ),
    );
  }
}

class _LanguageCard extends StatelessWidget {
  const _LanguageCard({required this.item, required this.isChosen});

  final LanguageCardItem item;
  final bool isChosen;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final (:profile, :lessonCount) = item;
    final lessons = switch (lessonCount) {
      0 => 'Lessons coming soon',
      1 => '1 lesson',
      _ => '$lessonCount lessons',
    };
    return GlassPanel(
      inkKey: ValueKey('language-card-${profile.language.name}'),
      onTap: () => context.go(Routes.language(profile.language)),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  profile.name,
                  style: textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (isChosen)
                PillChip(
                  label: 'YOUR LANGUAGE',
                  foreground: palette.chipFg,
                  background: palette.chipBg,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            profile.tagline,
            style: textTheme.bodyMedium?.copyWith(color: palette.muted),
          ),
          const SizedBox(height: 12),
          Text(lessons, style: textTheme.labelLarge),
        ],
      ),
    );
  }
}
