import 'package:flutter/foundation.dart';

import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/progress/progress_repository.dart';
import '../../../data/repositories/teacher/teacher_repository.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/progress.dart';
import '../../../domain/models/quiz.dart';
import '../../../domain/models/teacher_notes.dart';
import '../../../utils/clock.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../core/celebrations/celebration.dart';

/// A wrong choice of the current question, with the teacher's note on it.
typedef CoachedChoice = ({Choice choice, ChoiceCoaching coaching});

/// Runs one attempt at a lesson's quiz. Grading uses only the answer key
/// (`correctChoiceId`); nothing else can mark an answer right or wrong.
class QuizViewModel extends ChangeNotifier {
  QuizViewModel({
    required this.lessonId,
    required LessonRepository lessonRepository,
    required ProgressRepository progressRepository,
    required TeacherRepository teacherRepository,
    this.focus,
    Clock clock = DateTime.now,
    CelebrationSink? celebrations,
  })  : _lessonRepository = lessonRepository,
        _progressRepository = progressRepository,
        _teacherRepository = teacherRepository,
        _clock = clock,
        _celebrations = celebrations {
    load = Command0(_load)..execute();
    submit = Command0(_submit);
  }

  final String lessonId;

  /// The chosen language; good versions in others don't count toward
  /// completion.
  final CodeLanguage? focus;

  final LessonRepository _lessonRepository;
  final ProgressRepository _progressRepository;
  final TeacherRepository _teacherRepository;
  final Clock _clock;
  final CelebrationSink? _celebrations;

  late final Command0<void> load;
  late final Command0<Progress> submit;

  Lesson? _lesson;
  Quiz? _quiz;
  Quiz? get quiz => _quiz;

  TeacherNotes? _notes;

  /// Whether the lesson has teacher notes; without them the quiz shows no
  /// teacher at all.
  bool get hasTeacherNotes => _notes != null;

  /// Why the picked choice was tempting, when it was wrong and the lesson
  /// has notes.
  ChoiceCoaching? get selectedCoaching {
    final question = currentQuestion;
    final selected = selectedChoiceId;
    if (question == null || selected == null || question.isCorrect(selected)) {
      return null;
    }
    return _notes?.coachingFor(question.id)?.forChoice(selected);
  }

  /// Every wrong choice of the current question that has coaching, in
  /// choice order.
  List<CoachedChoice> get currentCoaching {
    final question = currentQuestion;
    final coaching = question == null ? null : _notes?.coachingFor(question.id);
    if (question == null || coaching == null) return const [];
    return List<CoachedChoice>.unmodifiable([
      for (final choice in question.choices)
        if (coaching.forChoice(choice.id) case final note?
            when !question.isCorrect(choice.id))
          (choice: choice, coaching: note),
    ]);
  }

  /// The title of [sectionId] in this lesson, for "Reread this part".
  String? sectionTitle(String sectionId) {
    for (final section in _lesson?.sections ?? const <Section>[]) {
      if (section.id == sectionId) return section.title;
    }
    return null;
  }

  int _index = 0;
  int get questionIndex => _index;

  List<String> _answers = const [];

  Question? get currentQuestion {
    final quiz = _quiz;
    return quiz == null || isFinished ? null : quiz.questions[_index];
  }

  /// The choice picked for the current question, or null if not answered yet.
  String? get selectedChoiceId =>
      _answers.length > _index ? _answers[_index] : null;

  bool get isAnswered => selectedChoiceId != null;

  bool get isFinished {
    final quiz = _quiz;
    return quiz != null && _index >= quiz.questions.length;
  }

  int get score {
    final quiz = _quiz;
    if (quiz == null) return 0;
    var correct = 0;
    for (var i = 0; i < _answers.length; i++) {
      if (quiz.questions[i].isCorrect(_answers[i])) correct++;
    }
    return correct;
  }

  bool get passed {
    final quiz = _quiz;
    return quiz != null && score >= quiz.passMark;
  }

  /// Locks in an answer for the current question. Answers can't be changed.
  void selectChoice(String choiceId) {
    if (isAnswered || currentQuestion == null) return;
    _answers = List.unmodifiable([..._answers, choiceId]);
    notifyListeners();
  }

  void next() {
    if (!isAnswered) return;
    _index++;
    notifyListeners();
    if (isFinished) submit.execute();
  }

  void restart() {
    _index = 0;
    _answers = const [];
    submit.clearResult();
    notifyListeners();
  }

  Future<Result<void>> _load() async {
    final lessonResult = await _lessonRepository.getLesson(lessonId);
    if (lessonResult case Error(:final error)) return Result.error(error);
    final lesson = (lessonResult as Ok<Lesson>).value;

    final quizResult = await _lessonRepository.getQuiz(lesson.quizId);
    if (quizResult case Error(:final error)) return Result.error(error);
    // No teacher notes (or unreadable ones) only hides the teacher.
    final notes = await _teacherRepository.notesOrNull(lessonId);

    _lesson = lesson;
    _quiz = (quizResult as Ok<Quiz>).value;
    _notes = notes;
    notifyListeners();
    return const Result.ok(null);
  }

  Future<Result<Progress>> _submit() async {
    final lesson = _lesson;
    if (lesson == null) return Result.error(Exception('Quiz not loaded'));

    final progressResult = await _progressRepository.getProgress(lessonId);
    if (progressResult case Error(:final error)) return Result.error(error);

    final before = (progressResult as Ok<Progress>).value;
    var progress = before.withQuizAttempt(score);
    final allSectionsViewed = lesson
        .sectionsFor(focus)
        .every((s) => progress.sectionsViewed.contains(s.id));
    if (passed && allSectionsViewed) {
      progress = progress.markCompleted(_clock());
    }

    final saveResult = await _progressRepository.saveProgress(progress);
    if (saveResult case Error(:final error)) return Result.error(error);
    if (_rewardFor(before: before, after: progress) case final event?) {
      await _celebrations?.celebrate(event: event, language: focus);
    }
    return Result.ok(progress);
  }

  /// Completing the lesson outranks passing the quiz; a failed attempt
  /// celebrates nothing (it can't earn a badge either).
  RewardEvent? _rewardFor({required Progress before, required Progress after}) {
    if (!before.isCompleted && after.isCompleted) {
      return RewardEvent.lessonCompleted;
    }
    return passed ? RewardEvent.quizPassed : null;
  }
}
