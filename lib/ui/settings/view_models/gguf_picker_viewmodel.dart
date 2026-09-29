import 'package:flutter/foundation.dart';

import '../../../data/repositories/ai_provider/ai_provider_repository.dart';
import '../../../data/repositories/gguf/gguf_repository.dart';
import '../../../domain/models/ai_provider.dart';
import '../../../domain/models/gguf_file.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// Pick a GGUF model from a Hugging Face repo and how to run it locally.
class GgufPickerViewModel extends ChangeNotifier {
  GgufPickerViewModel({
    required GgufRepository gguf,
    required AiProviderRepository providers,
  })  : _gguf = gguf,
        _providers = providers {
    load = Command1(_load);
    save = Command0(_save);
  }

  final GgufRepository _gguf;
  final AiProviderRepository _providers;

  late final Command1<List<GgufFile>, String> load;
  late final Command0<void> save;

  String _repo = '';
  List<GgufFile> _files = const [];
  GgufFile? _selected;
  GgufRuntime _runtime = GgufRuntime.ollama;

  String get repo => _repo;
  List<GgufFile> get files => _files;
  GgufFile? get selected => _selected;
  GgufRuntime get runtime => _runtime;

  String? get command => switch (_selected) {
        final file? => ggufCommand(_runtime, _repo, file.quant),
        null => null,
      };

  void select(GgufFile file) {
    _selected = file;
    notifyListeners();
  }

  void chooseRuntime(GgufRuntime runtime) {
    _runtime = runtime;
    notifyListeners();
  }

  Future<Result<List<GgufFile>>> _load(String repo) async {
    final id = repo.trim();
    final result = await _gguf.filesIn(id);
    _repo = id;
    _files = switch (result) {
      Ok(:final value) => value,
      Error() => const [],
    };
    _selected =
        _files.where((f) => f.isRecommended).firstOrNull ?? _files.firstOrNull;
    notifyListeners();
    return result;
  }

  Future<Result<void>> _save() {
    final file = _selected;
    if (file == null) {
      return Future.value(
          const Result.error(FormatException('Choose a file first')));
    }
    return _providers.save(AiProvider(
      id: _providers.newId(),
      presetId: ProviderPresetId.huggingFaceGguf,
      name: '${_repo.split('/').last} (${file.quant})',
      baseUrl: ggufBaseUrl(_runtime),
      model: ggufModelName(_runtime, _repo, file.quant),
    ));
  }
}
