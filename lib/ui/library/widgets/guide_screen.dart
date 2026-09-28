import 'package:flutter/material.dart';

import '../../core/ui/code_example_card.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/section_view.dart';
import '../../core/ui/settings_button.dart';
import '../view_models/guide_viewmodel.dart';

/// A reference guide. Its code is shown with its explanation straight away:
/// guides are for looking things up, not for predicting output.
class GuideScreen extends StatelessWidget {
  const GuideScreen({required this.viewModel, super.key});

  final GuideViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => Text(viewModel.guide?.title ?? ''),
          ),
          actions: const [SettingsButton()],
        ),
        body: LoadStateView(
          command: viewModel.load,
          onRetry: viewModel.load.execute,
          errorMessage: "Couldn't find that guide.",
          builder: (context) {
            final guide = viewModel.guide!;
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              itemCount: guide.sections.length,
              separatorBuilder: (_, __) => const SizedBox(height: 14),
              itemBuilder: (context, index) {
                final section = guide.sections[index];
                return GlassPanel(
                  child: SectionView(
                    section: section,
                    code: section.code == null
                        ? null
                        : CodeExampleCard(
                            sectionId: section.id,
                            code: section.code!,
                            isRevealed: true,
                            initialPrediction: '',
                            onPredictionChanged: (_) {},
                            onReveal: () {},
                          ),
                  ),
                );
              },
            );
          },
        ),
      );
}
