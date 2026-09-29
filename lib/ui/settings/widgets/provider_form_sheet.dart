import 'package:flutter/material.dart';

import '../../../domain/models/ai_provider.dart';
import '../../../domain/models/chat.dart';
import '../../../utils/result.dart';
import '../../core/ui/ai_error_text.dart';
import '../view_models/provider_form_viewmodel.dart';

/// Opens the Add / Edit provider form. True when it saved. The sheet owns
/// and disposes [viewModel].
Future<bool> showProviderForm(
  BuildContext context,
  ProviderFormViewModel viewModel,
) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => ProviderFormSheet(viewModel: viewModel),
  );
  return saved ?? false;
}

class ProviderFormSheet extends StatefulWidget {
  const ProviderFormSheet({required this.viewModel, super.key});

  final ProviderFormViewModel viewModel;

  @override
  State<ProviderFormSheet> createState() => _ProviderFormSheetState();
}

class _ProviderFormSheetState extends State<ProviderFormSheet> {
  late final TextEditingController _baseUrl =
      TextEditingController(text: widget.viewModel.baseUrl);
  late final TextEditingController _model =
      TextEditingController(text: widget.viewModel.model);
  final TextEditingController _key = TextEditingController();

  ProviderFormViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _vm.addListener(_syncFields);
  }

  /// The view model changes URL and model when a preset or a fetched model
  /// is chosen, and clears the key when the preset changes; keep the text
  /// fields in step.
  void _syncFields() {
    if (_baseUrl.text != _vm.baseUrl) _baseUrl.text = _vm.baseUrl;
    if (_model.text != _vm.model) _model.text = _vm.model;
    if (_key.text != _vm.key) _key.text = _vm.key;
  }

  @override
  void dispose() {
    _vm.removeListener(_syncFields);
    _vm.dispose();
    _baseUrl.dispose();
    _model.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await _vm.save.execute();
    if (mounted && _vm.save.completed) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge(
            [_vm, _vm.fetchModels, _vm.testConnection, _vm.save]),
        builder: (context, _) {
          final preset = _vm.preset;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            shrinkWrap: true,
            children: [
              Text(_vm.isEditing ? 'Edit provider' : 'Add provider',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              DropdownButtonFormField<ProviderPresetId>(
                key: const ValueKey('provider-preset'),
                initialValue: preset.id,
                decoration: const InputDecoration(labelText: 'Provider'),
                items: [
                  for (final p in ProviderFormViewModel.choosablePresets)
                    DropdownMenuItem(value: p.id, child: Text(p.name)),
                ],
                onChanged: _vm.isEditing
                    ? null
                    : (id) {
                        if (id != null) _vm.choosePreset(id);
                      },
              ),
              if (preset.setupTip case final tip?)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(tip, key: const ValueKey('provider-tip')),
                ),
              if (preset.helpUrl case final url?)
                SelectableText('More: $url',
                    style: Theme.of(context).textTheme.bodySmall),
              if (_vm.showsBaseUrl)
                TextField(
                  key: const ValueKey('provider-base-url'),
                  controller: _baseUrl,
                  onChanged: _vm.setBaseUrl,
                  decoration:
                      const InputDecoration(labelText: 'Server address'),
                ),
              _modelField(),
              if (_vm.showsKey) ..._keyFields(preset),
              if (_vm.problem case final problem?)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(problem, key: const ValueKey('provider-problem')),
                ),
              const SizedBox(height: 12),
              _actions(),
            ],
          );
        },
      );

  Widget _modelField() {
    final choices =
        _vm.models.isNotEmpty ? _vm.models : _vm.preset.suggestedModels;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('provider-model'),
                controller: _model,
                onChanged: _vm.setModel,
                decoration: const InputDecoration(labelText: 'Model'),
              ),
            ),
            TextButton(
              key: const ValueKey('provider-fetch-models'),
              onPressed:
                  _vm.fetchModels.running ? null : _vm.fetchModels.execute,
              child: const Text('Fetch models'),
            ),
          ],
        ),
        if (_vm.fetchModels.result case Error(:final error))
          Text(_errorText(error)),
        if (choices.length > 1 || _vm.models.isNotEmpty)
          Wrap(
            spacing: 8,
            children: [
              for (final id in choices)
                ChoiceChip(
                  key: ValueKey('model-$id'),
                  label: Text(id),
                  selected: _vm.model == id,
                  onSelected: (_) => _vm.setModel(id),
                ),
            ],
          ),
      ],
    );
  }

  List<Widget> _keyFields(ProviderPreset preset) => [
        TextField(
          key: const ValueKey('provider-key'),
          controller: _key,
          onChanged: _vm.setKey,
          obscureText: true,
          decoration: InputDecoration(
            labelText: preset.keyRule == KeyRule.optional
                ? 'API key (optional)'
                : 'API key',
            hintText: _vm.hasSavedKey ? 'Saved; leave blank to keep it' : null,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            _vm.rememberKey
                ? 'Your key is stored in this browser and sent only to '
                    '${preset.name}.'
                : 'Your key is kept only for this visit and sent only to '
                    '${preset.name}.',
            key: const ValueKey('provider-key-note'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        SwitchListTile(
          key: const ValueKey('provider-remember'),
          contentPadding: EdgeInsets.zero,
          value: _vm.rememberKey,
          onChanged: _vm.setRememberKey,
          title: const Text('Remember this key in this browser'),
          subtitle: const Text('Off: you enter it again next visit'),
        ),
      ];

  Widget _actions() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              OutlinedButton(
                key: const ValueKey('provider-test'),
                onPressed: _vm.testConnection.running || _vm.problem != null
                    ? null
                    : _vm.testConnection.execute,
                child: const Text('Test connection'),
              ),
              const Spacer(),
              FilledButton(
                key: const ValueKey('provider-save'),
                onPressed:
                    _vm.problem == null && !_vm.save.running ? _save : null,
                child: const Text('Save'),
              ),
            ],
          ),
          if (_testText() case final text?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(text, key: const ValueKey('provider-test-result')),
            ),
          if (_vm.save.result case Error(:final error))
            Text(saveErrorText(error),
                key: const ValueKey('provider-save-error')),
        ],
      );

  String? _testText() {
    if (_vm.testConnection.running) return 'Testing…';
    return switch (_vm.testConnection.result) {
      Ok() => 'Connected. The model answered.',
      Error(:final error) => _errorText(error),
      null => null,
    };
  }

  String _errorText(Exception error) => error is AiError
      ? aiErrorText(
          error,
          AiProvider(
            id: '',
            presetId: _vm.preset.id,
            name: _vm.preset.name,
            baseUrl: _vm.baseUrl,
            model: _vm.model,
          ),
        )
      : '$error';
}

/// Why a provider couldn't be saved, without exception type names.
String saveErrorText(Exception error) => switch (error) {
      FormatException(:final message) => "Couldn't save: $message",
      _ => "Couldn't save. Please try again.",
    };
