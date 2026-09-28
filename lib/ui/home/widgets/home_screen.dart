import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/resume_placement.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/pill_chip.dart';
import '../../core/ui/settings_button.dart';
import '../view_models/home_viewmodel.dart';

const double _minCardWidth = 260;
const double _gridSpacing = 14;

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

class _HomeBody extends StatelessWidget {
  const _HomeBody({required this.viewModel});

  final HomeViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        if (viewModel.resume case final resume?) ...[
          _ResumeCard(resume: resume, focusLabel: viewModel.focus?.label),
          const SizedBox(height: 24),
        ],
        Semantics(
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
        LayoutBuilder(
          builder: (context, constraints) {
            final columns =
                math.max(1, (constraints.maxWidth / _minCardWidth).floor());
            final width =
                (constraints.maxWidth - _gridSpacing * (columns - 1)) / columns;
            return Wrap(
              spacing: _gridSpacing,
              runSpacing: _gridSpacing,
              children: [
                for (final item in viewModel.languages)
                  SizedBox(
                    width: width,
                    child: _LanguageCard(
                      item: item,
                      isChosen: item.profile.language == viewModel.focus,
                    ),
                  ),
              ],
            );
          },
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
