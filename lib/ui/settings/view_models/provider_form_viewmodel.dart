import 'package:flutter/foundation.dart';

import '../../../data/repositories/ai_provider/ai_provider_repository.dart';
import '../../../domain/models/ai_provider.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// The Add / Edit provider form. Nothing is saved until [save] runs.
class ProviderFormViewModel extends ChangeNotifier {
  ProviderFormViewModel({
    required AiProviderRepository repository,
    this.editing,
  })  : _repository = repository,
        _presetId = editing?.presetId ?? ProviderPresetId.anthropic,
        _baseUrl =
            editing?.baseUrl ?? presetFor(ProviderPresetId.anthropic).baseUrl,
        _model = editing?.model ??
            presetFor(ProviderPresetId.anthropic).defaultModel,
        _rememberKey = editing?.rememberKey ?? true {
    fetchModels = Command0(_fetchModels);
    testConnection =
        Command0(() => _repository.testConnection(_draft, key: _typedKey));
    save = Command0(_save);
  }

  /// Presets offered here; GGUF has its own picker.
  static List<ProviderPreset> get choosablePresets => List.unmodifiable(
        providerPresets.where((p) => p.id != ProviderPresetId.huggingFaceGguf),
      );

  final AiProviderRepository _repository;
  final AiProvider? editing;

  late final String _id = editing?.id ?? _repository.newId();
  ProviderPresetId _presetId;
  String _baseUrl;
  String _model;
  String _key = '';
  bool _rememberKey;
  List<String> _models = const [];
  bool _disposed = false;

  late final Command0<List<String>> fetchModels;
  late final Command0<void> testConnection;
  late final Command0<void> save;

  bool get isEditing => editing != null;
  ProviderPreset get preset => presetFor(_presetId);
  String get baseUrl => _baseUrl;
  String get model => _model;
  String get key => _key;
  bool get rememberKey => _rememberKey;
  List<String> get models => _models;

  bool get showsKey => preset.keyRule != KeyRule.none;

  bool get showsBaseUrl =>
      preset.isLocal || preset.id == ProviderPresetId.custom;

  bool get hasSavedKey => editing != null && _repository.hasKey(editing!.id);

  String? get _typedKey => _key.trim().isEmpty ? null : _key.trim();

  /// The first thing stopping a save, in words; null when it can be saved.
  String? get problem {
    final uri = Uri.tryParse(_baseUrl.trim());
    if (uri == null ||
        !(uri.isScheme('http') || uri.isScheme('https')) ||
        uri.host.isEmpty) {
      return 'Enter a web address starting with http:// or https://';
    }
    if (_model.trim().isEmpty) {
      return 'Enter a model name, or use Fetch models';
    }
    if (preset.keyRule == KeyRule.required &&
        _typedKey == null &&
        !hasSavedKey) {
      return 'Enter your API key';
    }
    return null;
  }

  AiProvider get _draft => AiProvider(
        id: _id,
        presetId: _presetId,
        name: editing?.name ?? preset.name,
        baseUrl: _baseUrl.trim(),
        model: _model.trim(),
        rememberKey: _rememberKey,
      );

  void choosePreset(ProviderPresetId id) {
    if (isEditing || id == _presetId) return;
    _presetId = id;
    _baseUrl = preset.baseUrl;
    _model = preset.defaultModel;
    _key = '';
    _models = const [];
    testConnection.clearResult();
    fetchModels.clearResult();
    notifyListeners();
  }

  void setBaseUrl(String value) => _set(() => _baseUrl = value);
  void setModel(String value) => _set(() => _model = value);
  void setKey(String value) => _set(() => _key = value);
  void setRememberKey(bool value) => _set(() => _rememberKey = value);

  void _set(void Function() change) {
    change();
    notifyListeners();
  }

  Future<Result<List<String>>> _fetchModels() async {
    final result = await _repository.listModels(_draft, key: _typedKey);
    if (_disposed) return result;
    if (result case Ok(:final value)) {
      _models = value;
      notifyListeners();
    }
    return result;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<Result<void>> _save() async {
    final reason = problem;
    if (reason != null) return Result.error(FormatException(reason));
    return _repository.save(_draft, key: _typedKey);
  }
}
