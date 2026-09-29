import 'package:flutter/foundation.dart';

import '../../../data/repositories/ai_provider/ai_provider_repository.dart';
import '../../../data/repositories/gguf/gguf_repository.dart';
import '../../../domain/models/ai_provider.dart';
import '../../../utils/result.dart';
import 'provider_form_viewmodel.dart';

/// The AI teacher section of Settings.
class AiSettingsViewModel extends ChangeNotifier {
  AiSettingsViewModel({
    required AiProviderRepository providers,
    required GgufRepository gguf,
  })  : _providers = providers,
        _gguf = gguf;

  final AiProviderRepository _providers;
  // Used by ggufPicker(), added in the next task.
  // ignore: unused_field
  final GgufRepository _gguf;

  Map<String, Result<void>> _tests = const {};
  String? _testing;

  List<AiProvider> get providers => _providers.providers;
  String? get activeId => _providers.active?.id;
  bool hasKey(String providerId) => _providers.hasKey(providerId);
  bool isTesting(String providerId) => _testing == providerId;
  Result<void>? testResultFor(String providerId) => _tests[providerId];

  Future<Result<void>> setActive(String providerId) =>
      _thenNotify(_providers.setActive(providerId));

  Future<Result<void>> remove(String providerId) =>
      _thenNotify(_providers.remove(providerId));

  Future<Result<void>> forgetKey(String providerId) =>
      _thenNotify(_providers.forgetKey(providerId));

  Future<void> test(AiProvider provider) async {
    _testing = provider.id;
    notifyListeners();
    final result = await _providers.testConnection(provider);
    _tests = Map.unmodifiable({..._tests, provider.id: result});
    _testing = null;
    notifyListeners();
  }

  /// Call after a sheet saved a provider.
  void refresh() => notifyListeners();

  ProviderFormViewModel providerForm({AiProvider? editing}) =>
      ProviderFormViewModel(repository: _providers, editing: editing);

  Future<Result<void>> _thenNotify(Future<Result<void>> action) async {
    final result = await action;
    notifyListeners();
    return result;
  }
}
