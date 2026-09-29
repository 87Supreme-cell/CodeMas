import '../../../data/repositories/ai_provider/ai_provider_repository.dart';
import '../../../data/repositories/gguf/gguf_repository.dart';
import '../../../data/repositories/progress/progress_repository.dart';
import '../../../data/repositories/session/session_repository.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import 'ai_settings_viewmodel.dart';

/// Actions on the Settings screen. Theme and language live in their
/// app-wide view models; this holds only what Settings alone does.
class SettingsViewModel {
  SettingsViewModel({
    required ProgressRepository progressRepository,
    required SessionRepository sessionRepository,
    required AiProviderRepository aiProviderRepository,
    required GgufRepository ggufRepository,
  })  : _progressRepository = progressRepository,
        _sessionRepository = sessionRepository,
        _aiProviderRepository = aiProviderRepository,
        _ggufRepository = ggufRepository {
    resetProgress = Command0(_resetProgress);
  }

  final ProgressRepository _progressRepository;
  final SessionRepository _sessionRepository;
  final AiProviderRepository _aiProviderRepository;
  final GgufRepository _ggufRepository;

  /// Clears every lesson's progress and the recent lessons. The theme and
  /// the chosen language stay.
  late final Command0<void> resetProgress;

  /// The AI teacher section's view model; the section owns and disposes it.
  AiSettingsViewModel aiSettings() => AiSettingsViewModel(
        providers: _aiProviderRepository,
        gguf: _ggufRepository,
      );

  Future<Result<void>> _resetProgress() async {
    final result = await _progressRepository.resetAll();
    if (result case Error(:final error)) return Result.error(error);
    return _sessionRepository.clearRecent();
  }
}
