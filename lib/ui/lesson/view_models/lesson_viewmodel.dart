import 'package:flutter/foundation.dart';

import '../../../data/repositories/ai_teacher/ai_teacher_repository.dart';
import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/progress/progress_repository.dart';
import '../../../data/repositories/session/session_repository.dart';
import '../../../data/repositories/teacher/teacher_repository.dart';
import '../../../domain/ai_teacher/grounding.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/progress.dart';
import '../../../domain/models/resume_point.dart';
import '../../../domain/models/teacher_notes.dart';
import '../../../utils/clock.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../teacher/view_models/ask_viewmodel.dart';
import 'mistake_round.dart';

class LessonViewModel extends ChangeNotifier {
  LessonViewModel({
    required this.lessonId,
    required LessonRepository lessonRepository,
    required ProgressRepository progressRepository,
    required SessionRepository sessionRepository,
    required TeacherRepository teacherRepository,
    AiTeacherRepository? aiTeacherRepository,
    this.focus,
    Clock clock = DateTime.now,
  })  : _lessonRepository = lessonRepository,
        _progressRepository = progressRepository,
        _sessionRepository = sessionRepository,
        _teacherRepository = teacherRepository,
        _aiTeacherRepository = aiTeacherRepository,
        _clock = clock {
    load = Command0(_load)..execute();
  }

  final String lessonId;

  /// The chosen language: good versions in others are folded away.
  final CodeLanguage? focus;

  final LessonRepository _lessonRepository;
  final ProgressRepository _progressRepository;
  final SessionRepository _sessionRepository;
  final TeacherRepository _teacherRepository;
  final AiTeacherRepository? _aiTeacherRepository;
  final Clock _clock;

  late final Command0<void> load;

  Lesson? _lesson;
  Lesson? get lesson => _lesson;

  Progress _progress = const Progress.empty('');
  Progress get progress => _progress;

  TeacherNotes? _notes;

  /// The teacher's help for [sectionId]; null when the lesson has no
  /// teacher notes yet, which hides its "Ask the teacher" buttons.
  SectionHelp? helpFor(String sectionId) => _notes?.helpFor(sectionId);

  /// Builds the chat for [section]'s Ask the teacher sheet; null when the
  /// app has no AI teacher or the section has no notes. The chat starts
  /// empty each time the sheet opens.
  AskViewModel Function()? askFor(Section section) {
    final repository = _aiTeacherRepository;
    final lesson = _lesson;
    final help = helpFor(section.id);
    if (repository == null || lesson == null || help == null) return null;
    return () => AskViewModel(
          repository: repository,
          context: AskContext(
            lesson: lesson,
            section: section,
            help: help,
            language: focus ?? section.code?.language,
            roundAnswered: _tappedLines.containsKey(section.id),
          ),
        );
  }

  Map<String, String> _predictions = const {};
  Set<String> _revealed = const {};

  /// The line tapped in each played find-the-mistake round, by section id.
  Map<String, int> _tappedLines = const {};

  /// Progress writes run one after another. They're queued, not dropped,
  /// because several sections can be built in the same frame. A failed
  /// write is recovered so it never blocks the ones that follow.
  Future<void> _pendingProgress = Future.value();

  /// Resume-point writes, queued the same way and independent of progress:
  /// the screen drives these from where the learner is actually looking,
  /// not from which sections happen to have been built.
  Future<void> _pendingPosition = Future.value();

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

  /// The state of the find-the-mistake round in [section], which must have
  /// a `mistake`.
  MistakeRound roundFor(Section section) => MistakeRound(
        mistakeLine: section.mistake!.line,
        tappedLine: _tappedLines[section.id],
      );

  /// Plays the round in [section]: the first tap locks it, reveals the
  /// answer and records the section as viewed; later taps are ignored.
  void tapLine(Section section, int line) {
    if (_tappedLines.containsKey(section.id)) return;
    _tappedLines = Map.unmodifiable({..._tappedLines, section.id: line});
    notifyListeners();
    markSectionViewed(section.id);
  }

  /// Records [sectionId] as viewed, for progress. Queued so a failed write
  /// (an exception, not just an `Error` result) never stalls the sections
  /// that follow it; the caller can still await the individual attempt.
  Future<void> markSectionViewed(String sectionId) {
    final attempt = _pendingProgress.then((_) => _recordProgress(sectionId));
    _pendingProgress = attempt.catchError((Object error, StackTrace stack) {
      debugPrint('Could not record section $sectionId as viewed: $error');
    });
    return attempt;
  }

  /// Saves [sectionId] as where to resume, if it's a focused section (a
  /// folded good-version-in-another-language never becomes the resume
  /// point). The screen decides when the learner's position has actually
  /// changed; this doesn't run on every section that merely gets built.
  Future<void> recordPosition(String sectionId) {
    final attempt = _pendingPosition.then((_) => _recordPosition(sectionId));
    _pendingPosition = attempt.catchError((Object error, StackTrace stack) {
      debugPrint('Could not save resume point at $sectionId: $error');
    });
    return attempt;
  }

  Future<Result<void>> _load() async {
    final lessonResult = await _lessonRepository.getLesson(lessonId);
    if (lessonResult case Error(:final error)) return Result.error(error);
    final progressResult = await _progressRepository.getProgress(lessonId);
    if (progressResult case Error(:final error)) return Result.error(error);
    // No teacher notes (or unreadable ones) only hides the teacher.
    final notes = await _teacherRepository.notesOrNull(lessonId);

    _lesson = (lessonResult as Ok<Lesson>).value;
    _progress = (progressResult as Ok<Progress>).value;
    _notes = notes;
    notifyListeners();
    return const Result.ok(null);
  }

  Future<void> _recordProgress(String sectionId) async {
    if (_progress.sectionsViewed.contains(sectionId)) return;
    final updated = _progress.withSectionViewed(sectionId);
    final result = await _progressRepository.saveProgress(updated);
    if (result is Ok<void>) {
      _progress = updated;
      notifyListeners();
    }
  }

  Future<void> _recordPosition(String sectionId) async {
    if (!_focused.any((s) => s.id == sectionId)) return;
    // A failed save only costs the Resume card, so it isn't shown; the next
    // position recorded tries again.
    await _sessionRepository.saveResumePoint(ResumePoint(
      lessonId: lessonId,
      sectionId: sectionId,
      updatedAt: _clock(),
    ));
  }
}
