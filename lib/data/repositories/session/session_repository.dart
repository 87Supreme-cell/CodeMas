import '../../../domain/models/lesson.dart';
import '../../../domain/models/resume_point.dart';
import '../../../utils/result.dart';

/// The single source of truth for the chosen language and resume point.
abstract class SessionRepository {
  /// The chosen language, or null before the first choice.
  Future<Result<CodeLanguage?>> getLanguage();

  Future<Result<void>> saveLanguage(CodeLanguage language);

  Future<Result<void>> clearLanguage();

  /// Where the learner last was, or null if there is nothing to resume.
  Future<Result<ResumePoint?>> getResumePoint();

  Future<Result<void>> saveResumePoint(ResumePoint point);

  Future<Result<void>> clearResumePoint();
}
