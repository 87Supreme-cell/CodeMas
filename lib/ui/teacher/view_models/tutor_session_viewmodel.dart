import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/teacher/teacher_repository.dart';
import '../../../data/repositories/tutor_session/tutor_session_repository.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/teacher_notes.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../core/celebrations/celebration.dart';

/// One line of the conversation so far.
sealed class TranscriptEntry {
  const TranscriptEntry();
}

/// A step the teacher has said or asked.
final class TeacherLine extends TranscriptEntry {
  const TeacherLine(this.step);

  final TutorStep step;
}

/// The choice the learner picked, in its own words.
final class LearnerLine extends TranscriptEntry {
  const LearnerLine(this.text);

  final String text;
}

/// What the teacher says back to that choice.
final class ReactionLine extends TranscriptEntry {
  const ReactionLine(this.text, {required this.wasCorrect});

  final String text;
  final bool wasCorrect;
}

/// Some lines of a section's code, numbered from `firstLine`.
typedef CodeExcerpt = ({List<String> lines, int firstLine});

/// Runs one tutor session: the teacher's steps one at a time, the learner's
/// answers and the branches they lead to. Only reaching the end is saved,
/// marking the lesson's session finished; leaving midway discards the
/// session.
class TutorSessionViewModel extends ChangeNotifier {
  TutorSessionViewModel({
    required this.lessonId,
    required LessonRepository lessonRepository,
    required TeacherRepository teacherRepository,
    required TutorSessionRepository tutorSessionRepository,
    this.focus,
    CelebrationSink? celebrations,
  })  : _celebrations = celebrations,
        _lessonRepository = lessonRepository,
        _teacherRepository = teacherRepository,
        _tutorSessionRepository = tutorSessionRepository {
    load = Command0(_load)..execute();
  }

  final String lessonId;

  /// The chosen language, for "See it in `<language>`" at the end.
  final CodeLanguage? focus;

  final LessonRepository _lessonRepository;
  final TeacherRepository _teacherRepository;
  final TutorSessionRepository _tutorSessionRepository;
  final CelebrationSink? _celebrations;

  late final Command0<void> load;

  /// Whether this session has already been marked finished, so starting
  /// over and finishing again doesn't save it twice.
  bool _markedFinished = false;

  Lesson? _lesson;
  Lesson? get lesson => _lesson;

  TutorSession? _session;

  TutorStep? _current;

  /// The step waiting on the learner: Continue, a choice, or the end.
  TutorStep? get currentStep => _current;

  List<TranscriptEntry> _transcript = const [];
  List<TranscriptEntry> get transcript => _transcript;

  /// Right choices so far in this run; 0 again after [startOver].
  int get correctAnswers => _transcript
      .whereType<ReactionLine>()
      .where((line) => line.wasCorrect)
      .length;

  /// Moves a say step on to its next step.
  void continueOn() {
    final step = _current;
    if (step is SayStep) _advance(step.next, const []);
  }

  /// Answers the current ask step with [choice]: the choice and the
  /// teacher's reaction join the transcript, then the step it leads to.
  void choose(TutorChoice choice) {
    final step = _current;
    if (step is! AskStep || !step.choices.contains(choice)) return;
    _advance(choice.next, [
      LearnerLine(choice.text),
      ReactionLine(choice.reaction, wasCorrect: choice.correct),
    ]);
  }

  void startOver() {
    _begin();
    notifyListeners();
  }

  /// Whether the load failed because this lesson simply has no tutor
  /// session yet, rather than because the lesson itself failed to load.
  /// The session screen uses this to hide Retry, which couldn't help.
  bool get hasNoSession {
    final result = load.result;
    return result is Error<void> && result.error is TeacherNotesNotFound;
  }

  /// The code a say step shows: its `lines` of `sectionId`, or all of it.
  CodeExcerpt? codeFor(SayStep step) {
    final code = _sectionById(step.sectionId)?.code;
    if (code == null) return null;
    final all = codeLines(code.source);
    final range = step.lines;
    // The contract test keeps ranges inside the code; clamp anyway so a bad
    // file can't break the session.
    final end = range == null ? 0 : math.min(range.end, all.length);
    if (range == null || range.start > end) return (lines: all, firstLine: 1);
    return (
      lines: List<String>.unmodifiable(all.sublist(range.start - 1, end)),
      firstLine: range.start,
    );
  }

  /// The verified output a say step shows, from the lesson's content.
  String? outputFor(SayStep step) =>
      _sectionById(step.showOutput)?.code?.expectedOutput?.trimRight();

  /// The lesson's good version in the learner's language, if it has one.
  Section? get focusedGoodSection {
    final language = focus;
    if (language == null) return null;
    for (final section in _lesson?.sections ?? const <Section>[]) {
      final code = section.code;
      if (code != null &&
          code.language == language &&
          code.variant == CodeVariant.good) {
        return section;
      }
    }
    return null;
  }

  /// Whether the end step offers "See it in `<language>`".
  bool get offersFocusedGood {
    final step = _current;
    return step is EndStep &&
        step.openFocusedGood &&
        focusedGoodSection != null;
  }

  Section? _sectionById(String? id) {
    if (id == null) return null;
    for (final section in _lesson?.sections ?? const <Section>[]) {
      if (section.id == id) return section;
    }
    return null;
  }

  void _begin() {
    final session = _session;
    final first = session?.stepById(session.start);
    _current = first;
    _transcript = first == null
        ? const []
        : List<TranscriptEntry>.unmodifiable([TeacherLine(first)]);
  }

  void _advance(String nextId, List<TranscriptEntry> before) {
    final next = _session?.stepById(nextId);
    if (next == null) return;
    _current = next;
    _transcript = List<TranscriptEntry>.unmodifiable(
        [..._transcript, ...before, TeacherLine(next)]);
    notifyListeners();
    if (next is EndStep) unawaited(_markFinished());
  }

  /// Saves that the session reached its end, then celebrates. A failed save
  /// is only logged: the learner has still finished, and the session
  /// carries on as usual. Once per run of this view model.
  Future<void> _markFinished() async {
    if (_markedFinished) return;
    _markedFinished = true;
    final result = await _tutorSessionRepository.markFinished(lessonId);
    if (result case Error(:final error)) {
      debugPrint('Could not save the finished tutor session: $error');
    }
    await _celebrations?.celebrate(
      event: RewardEvent.tutorSessionFinished,
      language: focus,
    );
  }

  Future<Result<void>> _load() async {
    final lessonResult = await _lessonRepository.getLesson(lessonId);
    if (lessonResult case Error(:final error)) return Result.error(error);
    final notesResult = await _teacherRepository.getNotes(lessonId);
    if (notesResult case Error(:final error)) return Result.error(error);

    _lesson = (lessonResult as Ok<Lesson>).value;
    _session = (notesResult as Ok<TeacherNotes>).value.session;
    _begin();
    notifyListeners();
    return const Result.ok(null);
  }
}
