import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';
import '../../../utils/long_date.dart';
import '../../core/links/link_launcher.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/codey.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../view_models/certificate_viewmodel.dart';

const double _certificateCodeySize = 140;
const double _notYetCodeySize = 80;
const double _maxWidth = 480;

class CertificateScreen extends StatelessWidget {
  const CertificateScreen({required this.viewModel, super.key});

  final CertificateViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Certificate'),
          leading: BackButton(
            onPressed: () =>
                context.canPop() ? context.pop() : context.go(Routes.progress),
          ),
        ),
        body: LoadStateView(
          command: viewModel.load,
          onRetry: viewModel.load.execute,
          builder: (context) => ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxWidth),
                  child: GlassPanel(
                    padding: const EdgeInsets.all(24),
                    child: viewModel.isFinished
                        ? _Certificate(viewModel: viewModel)
                        : _NotYet(viewModel: viewModel),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class _Certificate extends StatelessWidget {
  const _Certificate({required this.viewModel});

  final CertificateViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final finishedAt = viewModel.finishedAt;
    final premiumUrl = viewModel.premiumUrl;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Codey(mood: CodeyMood.celebrating, size: _certificateCodeySize),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: Text(
            viewModel.title,
            key: const ValueKey('certificate-title'),
            textAlign: TextAlign.center,
            style:
                textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        if (finishedAt != null) ...[
          const SizedBox(height: 8),
          Text(
            'Finished on ${longDate(finishedAt)}',
            key: const ValueKey('certificate-date'),
            style: textTheme.titleMedium?.copyWith(color: palette.muted),
          ),
        ],
        const SizedBox(height: 12),
        Text(
          'Every lesson passed with 80% or more, and every Extra credit '
          'tour at half its points or more.',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: palette.muted),
        ),
        if (premiumUrl != null) ...[
          const SizedBox(height: 24),
          FilledButton.icon(
            key: const ValueKey('get-codemas-ai'),
            onPressed: () => openLink(context, premiumUrl),
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Get CodeMas AI'),
          ),
        ],
      ],
    );
  }
}

class _NotYet extends StatelessWidget {
  const _NotYet({required this.viewModel});

  final CertificateViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final line = viewModel.finishLine;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Codey(mood: CodeyMood.idle, size: _notYetCodeySize),
        const SizedBox(height: 12),
        Text(
          'Not at the finish line yet',
          key: const ValueKey('certificate-not-yet'),
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        if (line != null) ...[
          const SizedBox(height: 8),
          Text('${line.stepsDone} of ${line.stepCount} steps to the finish'),
        ],
        const SizedBox(height: 20),
        FilledButton(
          key: const ValueKey('certificate-see-progress'),
          onPressed: () => context.go(Routes.progress),
          child: const Text('See your progress'),
        ),
      ],
    );
  }
}
