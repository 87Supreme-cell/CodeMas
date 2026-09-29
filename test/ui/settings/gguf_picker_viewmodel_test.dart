import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/ai_provider.dart';
import 'package:reading_good_code/domain/models/gguf_file.dart';
import 'package:reading_good_code/ui/settings/view_models/gguf_picker_viewmodel.dart';
import 'package:reading_good_code/utils/result.dart';

import '../../testing/fakes.dart';

const _repo = 'bartowski/Llama-3.2-3B-Instruct-GGUF';

GgufPickerViewModel _picker(FakeGgufRepository gguf,
    [FakeAiProviderRepository? providers]) {
  final picker = GgufPickerViewModel(
      gguf: gguf, providers: providers ?? FakeAiProviderRepository());
  addTearDown(picker.dispose);
  return picker;
}

void main() {
  test('loading picks the recommended file and shows the Ollama command',
      () async {
    final gguf = FakeGgufRepository();
    final picker = _picker(gguf);
    await picker.load.execute('  $_repo ');
    expect(gguf.asked, [_repo]);
    expect(picker.selected?.quant, 'Q4_K_M');
    expect(picker.command, 'ollama pull hf.co/$_repo:Q4_K_M');
  });

  test('switching to llama.cpp changes the command', () async {
    final picker = _picker(FakeGgufRepository());
    await picker.load.execute(_repo);
    picker.chooseRuntime(GgufRuntime.llamaCpp);
    expect(picker.command, 'llama-server -hf $_repo:Q4_K_M --port 8080');
  });

  test('save adds a local provider for the chosen file and runtime', () async {
    final providers = FakeAiProviderRepository();
    final picker = _picker(FakeGgufRepository(), providers);
    await picker.load.execute(_repo);
    picker.select(sampleGgufFiles.last);
    await picker.save.execute();

    final saved = providers.providers.single;
    expect(saved.presetId, ProviderPresetId.huggingFaceGguf);
    expect(saved.baseUrl, 'http://localhost:11434/v1');
    expect(saved.model, 'hf.co/$_repo:Q8_0');
    expect(saved.name, 'Llama-3.2-3B-Instruct-GGUF (Q8_0)');
  });

  test('a load error keeps the error and no files', () async {
    final gguf = FakeGgufRepository()
      ..result = const Result.error(GgufNoFiles(_repo));
    final picker = _picker(gguf);
    await picker.load.execute(_repo);
    expect(picker.files, isEmpty);
    expect((picker.load.result! as Error<List<GgufFile>>).error,
        isA<GgufNoFiles>());
  });

  test('reloading with a failing repo clears the previous selection', () async {
    final gguf = FakeGgufRepository();
    final picker = _picker(gguf);
    await picker.load.execute(_repo);
    expect(picker.files, isNotEmpty);
    expect(picker.selected?.quant, 'Q4_K_M');

    gguf.result = const Result.error(GgufRepoNotFound('other/repo'));
    await picker.load.execute('other/repo');

    expect(picker.files, isEmpty);
    expect(picker.selected, isNull);
    expect(picker.command, isNull);
  });
}
