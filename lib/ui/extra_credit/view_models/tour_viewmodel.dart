import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../data/repositories/ai_teacher/ai_teacher_repository.dart';
import '../../../data/repositories/project/project_repository.dart';
import '../../../data/repositories/tour_progress/tour_progress_repository.dart';
import '../../../domain/ai_teacher/tour_grounding.dart';
import '../../../domain/models/help_budget.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/project.dart';
import '../../../domain/models/teacher_notes.dart';
import '../../../domain/models/tour_record.dart';
import '../../../domain/models/tour_score.dart';
import '../../../utils/clock.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../core/celebrations/celebration.dart';
import '../../teacher/view_models/ask_viewmodel.dart';
import '../../teacher/view_models/help_gate.dart';
import 'tour_help_gate.dart';

/// Lines shown above and below a stop's own lines.
const int tourContextLines = 3;

/// The part of a file the tour screen shows for one stop.
class CodeWindow {
  const CodeWindow({
    required this.lines,
    required this.firstLine,
    required this.highlight,
  });

  final List<String> lines;

  /// The file line number of `lines.first`.
  final int firstLine;
  final LineRange highlight;
}

/// One project's guided tour: which stop is showing, the answers and score,
/// the shared help budget, and the saved record behind "Continue tour".
class TourViewModel extends ChangeNotifier {
  TourViewModel({
    required this.projectId,
    required ProjectRepository projectRepository,
    required TourProgressRepository tourProgressRepository,
    AiTeacherRepository? aiTeacherRepository,
    CelebrationSink? celebrations,
    this.language,
    Clock clock = DateTime.now,
  })  : _projects = projectRepository,
        _tours = tourProgressRepository,
        _ai = aiTeacherRepository,
        _celebrations = celebrations,
        _clock = clock {
    load = Command0(_load)..execute();
  }

  final String projectId;
  final ProjectRepository _projects;
  final TourProgressRepository _tours;
  final AiTeacherRepository? _ai;
  final CelebrationSink? _celebrations;

  /// The chosen language, for the badge check; null skips it.
  final CodeLanguage? language;
  final Clock _clock;

  late final Command0<void> load;

  Project? _project;
  Map<String, String> _files = const {};
  TourRecord? _record;
  TourAttempt _attempt = const TourAttempt();

  /// Null means full.
  HelpBudget? _budget;
  bool _isAtEnd = false;
  int? _finalScore;
  int? _bestBefore;
  bool _disposed = false;

  /// Run-stop predictions typed so far; free text, never scored or saved.
  final Map<String, String> _predictions = {};

  Project get project => _project!;

  List<TourStop> get stops => project.tour;

  int get index => _attempt.stopIndex;

  TourStop get stop => stops[index];

  bool get isFirst => index == 0;

  bool get isLast => index == stops.length - 1;

  String get positionText => 'Stop ${index + 1} of ${stops.length}';

  int get score => _attempt.score;

  int get maxScore => maxScoreFor(project);

  String get scoreText => 'Score $score / $maxScore';

  /// The end view is showing: the tour was just finished.
  bool get isAtEnd => _isAtEnd;

  int? get finalScore => _finalScore;

  int? get bestScore => _record?.bestScore;

  bool get isNewBest {
    final score = _finalScore;
    final before = _bestBefore;
    return score != null && (before == null || score > before);
  }

  String fileText(String path) => _files[path] ?? '';

  /// The stop's lines with up to [tourContextLines] lines around them.
  CodeWindow get window {
    final lines = codeLines(fileText(stop.file));
    final first = math.max(1, stop.lines.start - tourContextLines);
    final last = math.min(lines.length, stop.lines.end + tourContextLines);
    return CodeWindow(
      lines: last < first
          ? const []
          : List.unmodifiable(lines.sublist(first - 1, last)),
      firstLine: first,
      highlight: stop.lines,
    );
  }

  /// A read stop, or a scored stop already answered or revealed.
  bool isOpen(TourStop stop) => !stop.isScored || _attempt.isOpen(stop.id);

  StopAnswer? answerFor(TourStop stop) => _attempt.answers[stop.id];

  bool isRevealed(TourStop stop) => _attempt.revealed.contains(stop.id);

  String predictionFor(TourStop stop) => _predictions[stop.id] ?? '';

  void setPrediction(String text) {
    _predictions[stop.id] = text;
  }

  HelpBudget get _fullOrSaved => _budget ?? HelpBudget.full(_clock());

  int get usesLeft => _fullOrSaved.usesAt(_clock());

  Duration? get refillIn => _fullOrSaved.refillIn(_clock());

  Future<Result<void>> _load() async {
    final projectResult = await _projects.getProject(projectId);
    if (_disposed) return const Result.ok(null);
    if (projectResult case Error(:final error)) return Result.error(error);
    final project = (projectResult as Ok<Project>).value;
    final filesResult = await _projects.getFiles(project);
    if (_disposed) return const Result.ok(null);
    if (filesResult case Error(:final error)) return Result.error(error);
    final saved = await _readRecord();
    if (_disposed) return const Result.ok(null);
    final record = saved.attempt == null ? saved.started(_clock()) : saved;
    final attempt = record.attempt!;
    _project = project;
    _files = (filesResult as Ok<Map<String, String>>).value;
    _record = record;
    _attempt =
        attempt.stopIndex < project.tour.length ? attempt : attempt.atStop(0);
    _budget = record.budget;
    notifyListeners();
    if (saved.attempt == null) await _save();
    return const Result.ok(null);
  }

  Future<TourRecord> _readRecord() async =>
      switch (await _tours.getRecord(projectId)) {
        Ok(:final value) => value,
        Error(:final error) => _emptyRecordAfter(error),
      };

  TourRecord _emptyRecordAfter(Object error) {
    debugPrint('Could not read the tour: $error');
    return TourRecord.empty(projectId);
  }

  /// Answers the current predict stop. Only the first pick counts.
  Future<void> choose(String choiceId) async {
    if (_isAtEnd) return;
    final current = stop;
    final question = current.question;
    if (question == null || _attempt.answers.containsKey(current.id)) return;
    _answer(current, isRight: question.isCorrect(choiceId), choiceId: choiceId);
    await _save();
  }

  /// Shows the current run stop's recorded output.
  Future<void> reveal() async {
    if (_isAtEnd) return;
    final current = stop;
    if (current.run == null || isRevealed(current)) return;
    _attempt = _attempt.withRevealed(current.id);
    notifyListeners();
    await _save();
  }

  /// "I got it" or "Not quite", after Reveal.
  Future<void> markRun({required bool gotIt}) async {
    if (_isAtEnd) return;
    final current = stop;
    if (!isRevealed(current) || _attempt.answers.containsKey(current.id)) {
      return;
    }
    _answer(current, isRight: gotIt);
    await _save();
  }

  void _answer(TourStop stop, {required bool isRight, String? choiceId}) {
    _attempt = _attempt.withAnswer(
      stop.id,
      StopAnswer.scored(
        isRight: isRight,
        helpUsed: _attempt.helpUsedOn(stop.id),
        choiceId: choiceId,
      ),
    );
    notifyListeners();
  }

  /// The next stop; on the last one, finishes the tour. Unanswered stops
  /// are skipped and score 0.
  Future<void> next() => isLast ? finish() : _goTo(index + 1);

  Future<void> back() async {
    if (!isFirst) await _goTo(index - 1);
  }

  /// Jumps to the stop a citation names.
  Future<void> goToStop(String stopId) async {
    final target = project.indexOfStop(stopId);
    if (target < 0 || _isAtEnd) return;
    await _goTo(target);
  }

  Future<void> _goTo(int target) async {
    if (_isAtEnd) return;
    _attempt = _attempt.atStop(target);
    notifyListeners();
    await _save();
  }

  /// Ends the attempt: the project is done, and the score replaces the
  /// best only when it is higher. The first finish celebrates the tour; a
  /// retake only checks for newly earned badges.
  Future<void> finish() async {
    if (_isAtEnd) return;
    final record = _current;
    final isFirstFinish = !record.isFinished;
    _bestBefore = record.bestScore;
    _finalScore = _attempt.score;
    _record = record.finished(_attempt.score);
    _isAtEnd = true;
    notifyListeners();
    _logFailure(await _tours.saveRecord(_record!));
    await _celebrations?.celebrate(
      event: isFirstFinish ? RewardEvent.tourCompleted : null,
      language: language,
    );
  }

  /// A fresh score and a full budget, from stop 1.
  Future<void> retake() async {
    final record = _current.started(_clock());
    _record = record;
    _attempt = record.attempt!;
    _budget = record.budget;
    _predictions.clear();
    _isAtEnd = false;
    _finalScore = null;
    _bestBefore = null;
    notifyListeners();
    await _save();
  }

  TourRecord get _current => _record!.withAttempt(_attempt).withBudget(_budget);

  Future<void> _save() async {
    if (_disposed) return;
    final record = _current;
    _record = record;
    _logFailure(await _tours.saveRecord(record));
  }

  void _logFailure(Result<void> result) {
    if (result case Error(:final error)) {
      debugPrint('Could not save the tour: $error');
    }
  }

  /// Help on [stopId] costs a use: a scored stop not yet answered.
  bool isHelpLimited(String stopId) {
    final target = project.stopById(stopId);
    return target != null && !isOpen(target);
  }

  /// Spends one use on [stopId] when help there is limited. False when
  /// none are left, or the tour is already over.
  bool spendHelp(String stopId) {
    if (_isAtEnd) return false;
    if (!isHelpLimited(stopId)) return true;
    final spent = _fullOrSaved.spend(_clock());
    if (spent == null) return false;
    _budget = spent;
    _attempt = _attempt.withHelpUsed(stopId);
    notifyListeners();
    unawaited(_save());
    return true;
  }

  /// Rebuilds listeners so a refill and the countdown show.
  void refreshBudget() => notifyListeners();

  HelpGate gateFor(TourStop stop) =>
      TourHelpGate(viewModel: this, stopId: stop.id);

  /// The stop as a text section, which is all the help sheet needs.
  Section sectionFor(TourStop stop) => Section(
        id: stop.id,
        kind: SectionKind.text,
        title: stop.title,
        body: stop.explanation,
      );

  /// Opens "Ask your own question" for [stop]; null without an AI teacher.
  AskViewModel Function()? askFor(TourStop stop) {
    final repository = _ai;
    if (repository == null) return null;
    return () => AskViewModel.forTour(
          repository: repository,
          context: TourAskContext(
            project: project,
            stop: stop,
            fileText: fileText(stop.file),
            answered: isOpen(stop),
          ),
          gate: gateFor(stop),
        );
  }

  @override
  void dispose() {
    _disposed = true;
    // A load still in flight will resume after dispose (e.g. a slow file
    // fetch outlasting the learner backing out); disposing load here would
    // make its own pending notifyListeners() throw, so only dispose it once
    // it is no longer running. The `_disposed` checks in _load and _save
    // keep this view model itself from touching listeners meanwhile.
    if (!load.running) load.dispose();
    super.dispose();
  }
}
