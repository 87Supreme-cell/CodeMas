import '../../../data/repositories/ai_provider/ai_provider_repository.dart';
import '../../../data/repositories/gguf/gguf_repository.dart';
import '../../../data/repositories/progress/progress_repository.dart';
import '../../../data/repositories/rewards/rewards_repository.dart';
import '../../../data/repositories/session/session_repository.dart';
import '../../../data/repositories/tutor_session/tutor_session_repository.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import 'ai_settings_viewmodel.dart';

/// Actions on the Settings screen. Theme and language live in their
/// app-wide view models; this holds only what Settings alone does.
class SettingsViewModel {
  SettingsViewModel({
    required ProgressRepository progressRepository,
    required SessionRepository sessionRepository,
    required TutorSessionRepository tutorSessionRepository,
    required AiProviderRepository aiProviderRepository,
    required GgufRepository ggufRepository,
    RewardsRepository? rewardsRepository,
  })  : _progressRepository = progressRepository,
        _sessionRepository = sessionRepository,
        _tutorSessionRepository = tutorSessionRepository,
        _aiProviderRepository = aiProviderRepository,
        _ggufRepository = ggufRepository,
        _rewardsRepository = rewardsRepository {
    resetProgress = Command0(_resetProgress);
  }

  final ProgressRepository _progressRepository;
  final SessionRepository _sessionRepository;
  final TutorSessionRepository _tutorSessionRepository;
  final AiProviderRepository _aiProviderRepository;
  final GgufRepository _ggufRepository;
  final RewardsRepository? _rewardsRepository;

  /// Clears every lesson's progress, the finished tutor sessions, the
  /// celebrated badges and the recent lessons. The theme, the chosen
  /// language, the Celebrations switch and tours stay.
  late final Command0<void> resetProgress;

  /// The AI teacher section's view model; the section owns and disposes it.
  AiSettingsViewModel aiSettings() => AiSettingsViewModel(
        providers: _aiProviderRepository,
        gguf: _ggufRepository,
      );

  Future<Result<void>> _resetProgress() async {
    final result = await _progressRepository.resetAll();
    if (result case Error(:final error)) return Result.error(error);
    final sessions = await _tutorSessionRepository.resetAll();
    if (sessions case Error(:final error)) return Result.error(error);
    if (_rewardsRepository case final rewards?) {
      if (await rewards.resetCelebrated() case Error(:final error)) {
        return Result.error(error);
      }
    }
    return _sessionRepository.clearRecent();
  }
}
