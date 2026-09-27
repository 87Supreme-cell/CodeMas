import '../../../domain/models/lesson.dart';
import '../../../domain/models/quiz.dart';
import '../../../utils/result.dart';
import '../../services/content_service.dart';
import 'lesson_repository.dart';

/// Serves bundled content, caching it after the first successful load.
class LessonRepositoryLocal implements LessonRepository {
  LessonRepositoryLocal({required ContentService contentService})
      : _contentService = contentService;

  final ContentService _contentService;
  List<Lesson>? _lessons;
  final Map<String, Quiz> _quizzes = {};

  @override
  Future<Result<List<Lesson>>> getLessons() async {
    final cached = _lessons;
    if (cached != null) return Result.ok(cached);
    final result = await _contentService.loadLessons();
    if (result case Ok(:final value)) _lessons = value;
    return result;
  }

  @override
  Future<Result<Lesson>> getLesson(String lessonId) async {
    final result = await getLessons();
    switch (result) {
      case Error(:final error):
        return Result.error(error);
      case Ok(:final value):
        for (final lesson in value) {
          if (lesson.id == lessonId) return Result.ok(lesson);
        }
        return Result.error(LessonNotFoundException(lessonId));
    }
  }

  @override
  Future<Result<Quiz>> getQuiz(String quizId) async {
    final cached = _quizzes[quizId];
    if (cached != null) return Result.ok(cached);
    final result = await _contentService.loadQuiz(quizId);
    if (result case Ok(:final value)) _quizzes[quizId] = value;
    return result;
  }
}

class LessonNotFoundException implements Exception {
  const LessonNotFoundException(this.lessonId);

  final String lessonId;

  @override
  String toString() => 'No lesson with id "$lessonId"';
}
