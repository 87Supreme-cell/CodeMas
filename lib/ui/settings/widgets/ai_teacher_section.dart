import 'package:flutter/material.dart';

import '../../../domain/models/ai_provider.dart';
import '../../../domain/models/chat.dart';
import '../../../utils/result.dart';
import '../../core/ui/ai_error_text.dart';
import '../../core/ui/glass_panel.dart';
import '../view_models/ai_settings_viewmodel.dart';
import 'gguf_picker_sheet.dart';
import 'provider_form_sheet.dart';

/// Settings: the learner's AI providers. Owns its view model.
class AiTeacherSection extends StatefulWidget {
  const AiTeacherSection({required this.create, super.key});

  final AiSettingsViewModel Function() create;

  @override
  State<AiTeacherSection> createState() => _AiTeacherSectionState();
}

class _AiTeacherSectionState extends State<AiTeacherSection> {
  late final AiSettingsViewModel _vm = widget.create();

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  Future<void> _openForm({AiProvider? editing}) async {
    final saved =
        await showProviderForm(context, _vm.providerForm(editing: editing));
    if (saved) _vm.refresh();
  }

  Future<void> _openGguf() async {
    final saved = await showGgufPicker(context, _vm.ggufPicker());
    if (saved) _vm.refresh();
  }

  Future<void> _confirmRemove(AiProvider provider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove ${provider.name}?'),
        content: const Text('Its saved key is removed too.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('confirm-remove'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true) await _report(_vm.remove(provider.id));
  }

  Future<void> _report(Future<Result<void>> action) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await action;
    if (result is Error<void>) {
      messenger.showSnackBar(
          const SnackBar(content: Text("Couldn't save that change.")));
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => GlassPanel(
          key: const ValueKey('settings-ai'),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('AI teacher',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                _vm.providers.isEmpty
                    ? 'Optional. Ask your own questions using a paid, free '
                        'or local model. The offline teacher works without it.'
                    : 'Questions go to the provider that is ticked.',
              ),
              for (final provider in _vm.providers) _providerTile(provider),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonal(
                    key: const ValueKey('ai-add-provider'),
                    onPressed: _openForm,
                    child: const Text('Add provider'),
                  ),
                  OutlinedButton(
                    key: const ValueKey('ai-add-gguf'),
                    onPressed: _openGguf,
                    child: const Text('Add a GGUF model from Hugging Face'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );

  Widget _providerTile(AiProvider provider) {
    final isActive = _vm.activeId == provider.id;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          key: ValueKey('ai-provider-${provider.id}'),
          contentPadding: EdgeInsets.zero,
          selected: isActive,
          leading: Icon(isActive
              ? Icons.radio_button_checked
              : Icons.radio_button_unchecked),
          title: Text(provider.name),
          subtitle: Text([
            provider.model,
            if (_vm.hasKey(provider.id)) 'key saved',
          ].join(' · ')),
          onTap: () => _report(_vm.setActive(provider.id)),
        ),
        Wrap(
          spacing: 4,
          children: [
            TextButton(
              key: ValueKey('ai-test-${provider.id}'),
              onPressed:
                  _vm.isTesting(provider.id) ? null : () => _vm.test(provider),
              child: const Text('Test'),
            ),
            TextButton(
              key: ValueKey('ai-edit-${provider.id}'),
              onPressed: () => _openForm(editing: provider),
              child: const Text('Edit'),
            ),
            if (_vm.hasKey(provider.id))
              TextButton(
                key: ValueKey('ai-forget-${provider.id}'),
                onPressed: () => _report(_vm.forgetKey(provider.id)),
                child: const Text('Forget key'),
              ),
            TextButton(
              key: ValueKey('ai-remove-${provider.id}'),
              onPressed: () => _confirmRemove(provider),
              child: const Text('Remove'),
            ),
          ],
        ),
        if (_testLine(provider) case final line?)
          Text(line, key: ValueKey('ai-test-result-${provider.id}')),
      ],
    );
  }

  String? _testLine(AiProvider provider) {
    if (_vm.isTesting(provider.id)) return 'Testing…';
    return switch (_vm.testResultFor(provider.id)) {
      Ok() => 'Connected.',
      Error(:final error) =>
        error is AiError ? aiErrorText(error, provider) : '$error',
      null => null,
    };
  }
}
