import 'package:flutter/foundation.dart';

import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/progress/progress_repository.dart';
import '../../../data/repositories/session/session_repository.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/resume_placement.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../core/lesson_progress.dart';
import '../../core/recent_lessons.dart';

/// A recent lesson: where it resumes, when it was last open, and whether
/// the learner has finished it.
typedef RecentItem = ({PlacedResume placed, DateTime openedAt, bool isDone});

class RecentViewModel extends ChangeNotifier {
  RecentViewModel({
    required LessonRepository lessonRepository,
    required ProgressRepository progressRepository,
    required SessionRepository sessionRepository,
    this.focus,
  })  : _lessonRepository = lessonRepository,
        _progressRepository = progressRepository,
        _sessionRepository = sessionRepository {
    load = Command0(_load)..execute();
  }

  final LessonRepository _lessonRepository;
  final ProgressRepository _progressRepository;
  final SessionRepository _sessionRepository;

  /// The chosen language, if any; it decides which sections count.
  final CodeLanguage? focus;

  late final Command0<void> load;

  List<RecentItem> _items = const [];

  /// Newest first.
  List<RecentItem> get items => _items;

  Future<Result<void>> _load() async {
    final lessonsResult = await _lessonRepository.getLessons();
    if (lessonsResult case Error(:final error)) return Result.error(error);
    final lessons = (lessonsResult as Ok<List<Lesson>>).value;

    final recent = await loadPlacedRecent(_sessionRepository, lessons, focus);
    final progress = await loadLessonProgress(
      _progressRepository,
      [for (final r in recent) r.placed.lesson],
    );
    final items = <RecentItem>[
      for (final (:point, :placed) in recent)
        (
          placed: placed,
          openedAt: point.updatedAt,
          isDone: progress[point.lessonId]?.isCompleted ?? false,
        ),
    ];
    _items = List.unmodifiable(items);
    notifyListeners();
    return const Result.ok(null);
  }
}
