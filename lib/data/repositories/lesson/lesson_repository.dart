import '../../../domain/models/lesson.dart';
import '../../../domain/models/quiz.dart';
import '../../../utils/result.dart';

/// The single source of truth for lessons and quizzes.
///
/// View models depend on this interface, never on the services behind it.
abstract class LessonRepository {
  /// All lessons, sorted by `order`.
  Future<Result<List<Lesson>>> getLessons();

  Future<Result<Lesson>> getLesson(String lessonId);

  Future<Result<Quiz>> getQuiz(String quizId);
}
