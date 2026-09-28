import 'package:flutter/foundation.dart';

import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/progress/progress_repository.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/progress.dart';
import '../../../domain/models/progress_report.dart';
import '../../../domain/models/quiz.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../core/lesson_progress.dart';

class ProgressViewModel extends ChangeNotifier {
  ProgressViewModel({
    required LessonRepository lessonRepository,
    required ProgressRepository progressRepository,
    this.language,
  })  : _lessonRepository = lessonRepository,
        _progressRepository = progressRepository {
    load = Command0(_load)..execute();
  }

  final LessonRepository _lessonRepository;
  final ProgressRepository _progressRepository;

  /// The chosen language, if any. Without one, only "All languages" shows.
  final CodeLanguage? language;

  late final Command0<void> load;

  List<Lesson> _lessons = const [];
  Map<String, Progress> _progress = const {};
  Map<String, int> _questionCounts = const {};

  bool _showAll = false;

  /// Whether the report counts every language rather than [language].
  bool get showAll => _showAll || language == null;

  void setShowAll(bool value) {
    if (language == null || value == _showAll) return;
    _showAll = value;
    notifyListeners();
  }

  ProgressReport get report => buildProgressReport(
        lessons: _lessons,
        progress: _progress,
        questionCounts: _questionCounts,
        focus: showAll ? null : language,
      );

  Future<Result<void>> _load() async {
    final lessonsResult = await _lessonRepository.getLessons();
    if (lessonsResult case Error(:final error)) return Result.error(error);
    final lessons = (lessonsResult as Ok<List<Lesson>>).value;

    final questionCounts = <String, int>{};
    for (final lesson in lessons) {
      switch (await _lessonRepository.getQuiz(lesson.quizId)) {
        case Ok<Quiz>(:final value):
          questionCounts[lesson.id] = value.questions.length;
        case Error(:final error):
          debugPrint('No quiz for ${lesson.id}: $error');
      }
    }

    _lessons = lessons;
    _progress = await loadLessonProgress(_progressRepository, lessons);
    _questionCounts = Map.unmodifiable(questionCounts);
    notifyListeners();
    return const Result.ok(null);
  }
}
