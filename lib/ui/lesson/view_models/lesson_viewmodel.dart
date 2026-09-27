import 'package:flutter/foundation.dart';

import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/progress/progress_repository.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/progress.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

class LessonViewModel extends ChangeNotifier {
  LessonViewModel({
    required this.lessonId,
    required LessonRepository lessonRepository,
    required ProgressRepository progressRepository,
  })  : _lessonRepository = lessonRepository,
        _progressRepository = progressRepository {
    load = Command0(_load)..execute();
    markSectionViewed = Command1(_markSectionViewed);
  }

  final String lessonId;
  final LessonRepository _lessonRepository;
  final ProgressRepository _progressRepository;

  late final Command0<void> load;
  late final Command1<void, String> markSectionViewed;

  Lesson? _lesson;
  Lesson? get lesson => _lesson;

  Progress _progress = const Progress.empty('');
  Progress get progress => _progress;

  Map<String, String> _predictions = const {};
  Set<String> _revealed = const {};

  /// What the learner guessed a code section would print, if anything.
  String predictionFor(String sectionId) => _predictions[sectionId] ?? '';

  bool isRevealed(String sectionId) => _revealed.contains(sectionId);

  void updatePrediction(String sectionId, String prediction) {
    _predictions = Map.unmodifiable({..._predictions, sectionId: prediction});
    // No notify: the text field already shows what was typed.
  }

  /// Shows the real output and explanation for a code section.
  void reveal(String sectionId) {
    if (_revealed.contains(sectionId)) return;
    _revealed = Set.unmodifiable({..._revealed, sectionId});
    notifyListeners();
    markSectionViewed.execute(sectionId);
  }

  Future<Result<void>> _load() async {
    final lessonResult = await _lessonRepository.getLesson(lessonId);
    if (lessonResult case Error(:final error)) return Result.error(error);
    final progressResult = await _progressRepository.getProgress(lessonId);
    if (progressResult case Error(:final error)) return Result.error(error);

    _lesson = (lessonResult as Ok<Lesson>).value;
    _progress = (progressResult as Ok<Progress>).value;
    notifyListeners();
    return const Result.ok(null);
  }

  Future<Result<void>> _markSectionViewed(String sectionId) async {
    if (_progress.sectionsViewed.contains(sectionId)) {
      return const Result.ok(null);
    }
    final updated = _progress.withSectionViewed(sectionId);
    final result = await _progressRepository.saveProgress(updated);
    if (result is Ok<void>) {
      _progress = updated;
      notifyListeners();
    }
    return result;
  }
}
