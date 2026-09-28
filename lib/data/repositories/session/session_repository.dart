import '../../../domain/models/lesson.dart';
import '../../../domain/models/resume_point.dart';
import '../../../utils/result.dart';

/// The single source of truth for the chosen language and recent lessons.
abstract class SessionRepository {
  /// The chosen language, or null before the first choice.
  Future<Result<CodeLanguage?>> getLanguage();

  Future<Result<void>> saveLanguage(CodeLanguage language);

  Future<Result<void>> clearLanguage();

  /// Lessons the learner opened, newest first, each with where they
  /// stopped. The first one is where to resume.
  Future<Result<List<ResumePoint>>> getRecent();

  /// Records [point] as the newest entry, replacing any earlier one for
  /// the same lesson.
  Future<Result<void>> saveResumePoint(ResumePoint point);

  /// Drops the entry for [lessonId], e.g. when that lesson no longer exists.
  Future<Result<void>> removeRecent(String lessonId);

  Future<Result<void>> clearRecent();
}
