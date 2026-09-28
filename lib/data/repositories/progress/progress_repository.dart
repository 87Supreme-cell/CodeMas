import '../../../domain/models/progress.dart';
import '../../../utils/result.dart';

/// The single source of truth for the learner's progress.
abstract class ProgressRepository {
  /// Progress for one lesson; an empty record if the lesson hasn't been started.
  Future<Result<Progress>> getProgress(String lessonId);

  Future<Result<void>> saveProgress(Progress progress);

  /// Clears every lesson's progress.
  Future<Result<void>> resetAll();
}
