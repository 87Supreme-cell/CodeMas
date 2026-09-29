import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/gguf_file.dart';
import '../../../utils/result.dart';
import '../../core/themes/app_theme.dart';
import '../view_models/gguf_picker_viewmodel.dart';
import 'provider_form_sheet.dart' show saveErrorText;

/// Opens the GGUF picker. True when it saved a provider. The sheet owns and
/// disposes [viewModel].
Future<bool> showGgufPicker(
  BuildContext context,
  GgufPickerViewModel viewModel,
) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => GgufPickerSheet(viewModel: viewModel),
  );
  return saved ?? false;
}

class GgufPickerSheet extends StatefulWidget {
  const GgufPickerSheet({required this.viewModel, super.key});

  final GgufPickerViewModel viewModel;

  @override
  State<GgufPickerSheet> createState() => _GgufPickerSheetState();
}

class _GgufPickerSheetState extends State<GgufPickerSheet> {
  final TextEditingController _repo = TextEditingController();

  GgufPickerViewModel get _vm => widget.viewModel;

  @override
  void dispose() {
    _vm.dispose();
    _repo.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await _vm.save.execute();
    if (!mounted || !_vm.save.completed) return;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) navigator.pop(true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([_vm, _vm.load, _vm.save]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          shrinkWrap: true,
          children: [
            Text('GGUF model from Hugging Face',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            const Text('Paste a repo id, pick a file, then run the command '
                'on this computer.'),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('gguf-repo'),
                    controller: _repo,
                    decoration: const InputDecoration(
                      labelText: 'Repo',
                      hintText: 'bartowski/Llama-3.2-3B-Instruct-GGUF',
                    ),
                    onSubmitted: _vm.load.execute,
                  ),
                ),
                TextButton(
                  key: const ValueKey('gguf-load'),
                  onPressed: _vm.load.running
                      ? null
                      : () => _vm.load.execute(_repo.text),
                  child: const Text('List files'),
                ),
              ],
            ),
            if (_vm.load.result case Error(:final error))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child:
                    Text(_loadError(error), key: const ValueKey('gguf-error')),
              ),
            for (final file in _vm.files) _fileTile(file),
            if (_vm.command case final command?) ..._runSteps(command),
          ],
        ),
      );

  Widget _fileTile(GgufFile file) {
    final isChosen = _vm.selected?.path == file.path;
    return ListTile(
      key: ValueKey('gguf-file-${file.path}'),
      contentPadding: EdgeInsets.zero,
      selected: isChosen,
      leading: Icon(
          isChosen ? Icons.radio_button_checked : Icons.radio_button_unchecked),
      title: Text(file.quant),
      subtitle: Text([
        file.sizeLabel,
        if (file.parts > 1) '${file.parts} parts',
      ].join(' · ')),
      trailing: file.isRecommended
          ? const Chip(label: Text('Good start'))
          : file.isLarge
              ? const Chip(label: Text('Needs a strong machine'))
              : null,
      onTap: () => _vm.select(file),
    );
  }

  List<Widget> _runSteps(String command) => [
        const SizedBox(height: 12),
        SegmentedButton<GgufRuntime>(
          key: const ValueKey('gguf-runtime'),
          segments: const [
            ButtonSegment(value: GgufRuntime.ollama, label: Text('Ollama')),
            ButtonSegment(
                value: GgufRuntime.llamaCpp, label: Text('llama.cpp')),
          ],
          selected: {_vm.runtime},
          onSelectionChanged: (choice) => _vm.chooseRuntime(choice.single),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: SelectableText(
                command,
                key: const ValueKey('gguf-command'),
                style: const TextStyle(fontFamily: codeFontFamily),
              ),
            ),
            IconButton(
              key: const ValueKey('gguf-copy'),
              tooltip: 'Copy',
              icon: const Icon(Icons.copy),
              onPressed: () => Clipboard.setData(ClipboardData(text: command)),
            ),
          ],
        ),
        if (_vm.runtime == GgufRuntime.ollama)
          const Text('Ollama also needs OLLAMA_ORIGINS set to allow this '
              'site; see the Ollama tip in Add provider.'),
        const SizedBox(height: 8),
        FilledButton(
          key: const ValueKey('gguf-save'),
          onPressed: _vm.save.running ? null : _save,
          child: const Text('Save'),
        ),
        if (_vm.save.result case Error(:final error))
          Text(saveErrorText(error), key: const ValueKey('gguf-save-error')),
      ];

  String _loadError(Exception error) => switch (error) {
        GgufRepoNotFound(:final repo) =>
          'No Hugging Face repo "$repo", or it needs you to sign in.',
        GgufNoFiles() => 'That repo has no GGUF files.',
        GgufUnreachable() => "Couldn't reach Hugging Face. Try again.",
        _ => '$error',
      };
}
