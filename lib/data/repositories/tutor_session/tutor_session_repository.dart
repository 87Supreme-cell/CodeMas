import '../../../utils/result.dart';

/// The single source of truth for which tutor sessions have been finished.
abstract class TutorSessionRepository {
  /// Ids of the lessons whose tutor session reached its end at least once;
  /// none when the saved set can't be read (the next save replaces it).
  Future<Result<Set<String>>> finishedLessonIds();

  /// Records that [lessonId]'s session reached its end. Finishing it again
  /// changes nothing.
  Future<Result<void>> markFinished(String lessonId);

  /// Clears every finished session.
  Future<Result<void>> resetAll();
}
