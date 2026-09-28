import '../../../data/repositories/progress/progress_repository.dart';
import '../../../data/repositories/session/session_repository.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// Actions on the Settings screen. Theme and language live in their
/// app-wide view models; this holds only what Settings alone does.
class SettingsViewModel {
  SettingsViewModel({
    required ProgressRepository progressRepository,
    required SessionRepository sessionRepository,
  })  : _progressRepository = progressRepository,
        _sessionRepository = sessionRepository {
    resetProgress = Command0(_resetProgress);
  }

  final ProgressRepository _progressRepository;
  final SessionRepository _sessionRepository;

  /// Clears every lesson's progress and the resume point. The theme and the
  /// chosen language stay.
  late final Command0<void> resetProgress;

  Future<Result<void>> _resetProgress() async {
    final result = await _progressRepository.resetAll();
    if (result case Error(:final error)) return Result.error(error);
    return _sessionRepository.clearResumePoint();
  }
}
