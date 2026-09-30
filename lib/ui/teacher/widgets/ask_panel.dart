import 'package:flutter/material.dart';

import '../../../domain/ai_teacher/answer_parser.dart';
import '../../../domain/ai_teacher/grounding.dart';
import '../../../domain/models/ai_provider.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/ai_error_text.dart';
import '../view_models/ask_viewmodel.dart';

const String _disclaimer =
    'AI answer. It can be wrong; the lesson is the source of truth.';

/// "Ask your own question": a short chat with the learner's AI provider,
/// under the offline notes in the Ask the teacher sheet.
class AskPanel extends StatefulWidget {
  const AskPanel({
    required this.viewModel,
    required this.onCite,
    required this.onOpenSettings,
    super.key,
  });

  final AskViewModel viewModel;
  final ValueChanged<CitationTarget> onCite;
  final VoidCallback onOpenSettings;

  @override
  State<AskPanel> createState() => _AskPanelState();
}

class _AskPanelState extends State<AskPanel> {
  final TextEditingController _question = TextEditingController();

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  void _send() {
    final text = _question.text;
    if (text.trim().isEmpty) return;
    _question.clear();
    widget.viewModel.ask(text);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final viewModel = widget.viewModel;
          final provider = viewModel.provider;
          final textTheme = Theme.of(context).textTheme;
          return Column(
            key: const ValueKey('ask-panel'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Ask your own question', style: textTheme.titleMedium),
              const SizedBox(height: 4),
              if (provider == null)
                _SetUpCard(onOpenSettings: widget.onOpenSettings)
              else ...[
                Text(
                  'Answers from ${provider.name} (${provider.model})',
                  key: const ValueKey('ask-provider'),
                  style: textTheme.bodySmall,
                ),
                for (final (index, exchange) in viewModel.exchanges.indexed)
                  _ExchangeView(
                    key: ValueKey('ask-exchange-$index'),
                    exchange: exchange,
                    answer: viewModel.parsed(exchange),
                    provider: provider,
                    onCite: widget.onCite,
                  ),
                const SizedBox(height: 8),
                if (viewModel.isFull && !viewModel.isAnswering)
                  _FullRow(onStartOver: viewModel.startOver)
                else
                  _InputRow(
                    controller: _question,
                    isAnswering: viewModel.isAnswering,
                    isLocked: viewModel.isLocked,
                    onSend: _send,
                    onStop: viewModel.stop,
                  ),
              ],
            ],
          );
        },
      );
}

class _SetUpCard extends StatelessWidget {
  const _SetUpCard({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Set up an AI teacher in Settings to ask your own questions. '
                'It can use a free or local model.',
              ),
              const SizedBox(height: 8),
              FilledButton.tonal(
                key: const ValueKey('ask-setup'),
                onPressed: onOpenSettings,
                child: const Text('Open Settings'),
              ),
            ],
          ),
        ),
      );
}

class _InputRow extends StatelessWidget {
  const _InputRow({
    required this.controller,
    required this.isAnswering,
    required this.isLocked,
    required this.onSend,
    required this.onStop,
  });

  final TextEditingController controller;
  final bool isAnswering;
  final bool isLocked;
  final VoidCallback onSend;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: TextField(
              key: const ValueKey('ask-input'),
              controller: controller,
              enabled: !isAnswering && !isLocked,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: const InputDecoration(
                hintText: 'Type a question about this section',
              ),
            ),
          ),
          if (isAnswering)
            IconButton(
              key: const ValueKey('ask-stop'),
              tooltip: 'Stop',
              onPressed: onStop,
              icon: const Icon(Icons.stop_circle_outlined),
            )
          else
            IconButton(
              key: const ValueKey('ask-send'),
              tooltip: 'Send',
              onPressed: isLocked ? null : onSend,
              icon: const Icon(Icons.send),
            ),
        ],
      );
}

class _FullRow extends StatelessWidget {
  const _FullRow({required this.onStartOver});

  final VoidCallback onStartOver;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          const Expanded(child: Text('This chat is full.')),
          TextButton(
            key: const ValueKey('ask-start-over'),
            onPressed: onStartOver,
            child: const Text('Start over'),
          ),
        ],
      );
}

class _ExchangeView extends StatelessWidget {
  const _ExchangeView({
    required this.exchange,
    required this.answer,
    required this.provider,
    required this.onCite,
    super.key,
  });

  final ChatExchange exchange;
  final ParsedAnswer answer;
  final AiProvider provider;
  final ValueChanged<CitationTarget> onCite;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final error = exchange.error;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                exchange.question,
                style: TextStyle(color: scheme.onPrimaryContainer),
              ),
            ),
          ),
          const SizedBox(height: 8),
          for (final segment in answer.segments) _SegmentView(segment: segment),
          if (!exchange.finished && exchange.answer.isEmpty)
            const Text('Thinking…'),
          if (exchange.stopped) const Text('(Stopped)'),
          if (error != null)
            Container(
              key: const ValueKey('ask-error'),
              child: Text(
                aiErrorText(error, provider),
                style: TextStyle(color: scheme.error),
              ),
            ),
          if (answer.citations.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final citation in answer.citations)
                  ActionChip(
                    key: ValueKey('cite-${citation.id}'),
                    avatar: const Icon(Icons.bookmark_outline, size: 18),
                    label: Text('See: ${citation.title}'),
                    onPressed: () => onCite(citation),
                  ),
              ],
            ),
          if (exchange.finished && error == null && exchange.answer.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                _disclaimer,
                key: const ValueKey('ask-disclaimer'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

class _SegmentView extends StatelessWidget {
  const _SegmentView({required this.segment});

  final AnswerSegment segment;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: switch (segment) {
        TextSegment(:final text) => Text.rich(_withInlineCode(text)),
        CodeSegment(:final code) => Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: SelectableText(
              code,
              style: const TextStyle(fontFamily: codeFontFamily),
            ),
          ),
        BeyondSegment(:final text) => Container(
            key: const ValueKey('ask-beyond'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: scheme.outline),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Beyond this lesson',
                    style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 4),
                Text(text),
              ],
            ),
          ),
      },
    );
  }
}

/// Text with `backtick` spans shown in the code font. With an odd number of
/// backticks (a reply still arriving) the last span is code; that's fine.
TextSpan _withInlineCode(String text) {
  final parts = text.split('`');
  return TextSpan(children: [
    for (final (index, part) in parts.indexed)
      TextSpan(
        text: part,
        style: index.isOdd ? const TextStyle(fontFamily: codeFontFamily) : null,
      ),
  ]);
}
