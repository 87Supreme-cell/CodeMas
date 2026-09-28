import 'package:flutter/foundation.dart';

import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/progress/progress_repository.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/progress.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// A lesson plus the learner's progress in it, for one row of the list.
typedef LessonListItem = ({Lesson lesson, Progress progress});

class LessonListViewModel extends ChangeNotifier {
  LessonListViewModel({
    required LessonRepository lessonRepository,
    required ProgressRepository progressRepository,
    this.focus,
  })  : _lessonRepository = lessonRepository,
        _progressRepository = progressRepository {
    load = Command0(_load)..execute();
  }

  final LessonRepository _lessonRepository;
  final ProgressRepository _progressRepository;

  /// Lists only lessons that include this language; all of them when null.
  final CodeLanguage? focus;

  late final Command0<void> load;

  List<LessonListItem> _items = const [];
  List<LessonListItem> get items => _items;

  Future<Result<void>> _load() async {
    final lessonsResult = await _lessonRepository.getLessons();
    if (lessonsResult case Error(:final error)) return Result.error(error);
    final lessons = (lessonsResult as Ok<List<Lesson>>).value;

    final items = <LessonListItem>[];
    for (final lesson in lessons.where(_isFocused)) {
      // Unreadable progress shows as "not started" rather than hiding the
      // lesson; the lesson screen reports the error when opened.
      final progress = switch (await _progressRepository.getProgress(lesson.id)) {
        Ok(:final value) => value,
        Error() => Progress.empty(lesson.id),
      };
      items.add((lesson: lesson, progress: progress));
    }
    _items = List.unmodifiable(items);
    notifyListeners();
    return const Result.ok(null);
  }

  bool _isFocused(Lesson lesson) =>
      focus == null || lesson.languages.contains(focus);
}
