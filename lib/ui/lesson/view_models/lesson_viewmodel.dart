import 'package:flutter/foundation.dart';

import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/progress/progress_repository.dart';
import '../../../data/repositories/session/session_repository.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/progress.dart';
import '../../../domain/models/resume_point.dart';
import '../../../utils/clock.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

class LessonViewModel extends ChangeNotifier {
  LessonViewModel({
    required this.lessonId,
    required LessonRepository lessonRepository,
    required ProgressRepository progressRepository,
    required SessionRepository sessionRepository,
    this.focus,
    Clock clock = DateTime.now,
  })  : _lessonRepository = lessonRepository,
        _progressRepository = progressRepository,
        _sessionRepository = sessionRepository,
        _clock = clock {
    load = Command0(_load)..execute();
  }

  final String lessonId;

  /// The chosen language: good versions in others are folded away.
  final CodeLanguage? focus;

  final LessonRepository _lessonRepository;
  final ProgressRepository _progressRepository;
  final SessionRepository _sessionRepository;
  final Clock _clock;

  late final Command0<void> load;

  Lesson? _lesson;
  Lesson? get lesson => _lesson;

  Progress _progress = const Progress.empty('');
  Progress get progress => _progress;

  Map<String, String> _predictions = const {};
  Set<String> _revealed = const {};

  /// Section writes run one after another. They're queued, not dropped,
  /// because several sections can be built in the same frame.
  Future<void> _pending = Future.value();

  /// Focused sections up to and including the last code example; the
  /// folded languages go right after these.
  List<Section> get leadingSections => _focused.sublist(0, _lastCodeIndex + 1);

  /// Focused sections after the last code example, such as a reading key.
  List<Section> get trailingSections => _focused.sublist(_lastCodeIndex + 1);

  /// Good versions in other languages, shown folded.
  List<Section> get otherLanguageSections =>
      _lesson?.otherLanguageSections(focus) ?? const [];

  List<Section> get _focused => _lesson?.sectionsFor(focus) ?? const [];

  int get _lastCodeIndex =>
      _focused.lastIndexWhere((s) => s.kind == SectionKind.code);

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
    markSectionViewed(sectionId);
  }

  /// Records [sectionId] as viewed and, if it's a focused section, as the
  /// place to resume.
  Future<void> markSectionViewed(String sectionId) =>
      _pending = _pending.then((_) => _record(sectionId));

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

  Future<void> _record(String sectionId) async {
    if (_focused.any((s) => s.id == sectionId)) {
      // A failed save only costs the Resume card, so it isn't shown; the
      // next section viewed tries again.
      await _sessionRepository.saveResumePoint(ResumePoint(
        lessonId: lessonId,
        sectionId: sectionId,
        updatedAt: _clock(),
      ));
    }
    if (_progress.sectionsViewed.contains(sectionId)) return;
    final updated = _progress.withSectionViewed(sectionId);
    final result = await _progressRepository.saveProgress(updated);
    if (result is Ok<void>) {
      _progress = updated;
      notifyListeners();
    }
  }
}
