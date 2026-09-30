import 'dart:math' as math;

import 'help_budget.dart';
import 'json_fields.dart';
import 'tour_score.dart';

const Set<String> _attemptKeys = {
  'stopIndex',
  'answers',
  'revealed',
  'helpUsed',
};
const Set<String> _recordKeys = {
  'projectId',
  'attempt',
  'bestScore',
  'finished',
  'budget',
};

/// One run through a tour, saved as it goes so "Continue tour" resumes it.
class TourAttempt {
  const TourAttempt({
    this.stopIndex = 0,
    this.answers = const {},
    this.revealed = const {},
    this.helpUsed = const {},
  });

  factory TourAttempt.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json)..onlyKeys(_attemptKeys);
    return TourAttempt(
      stopIndex: fields.integer('stopIndex'),
      answers: Map.unmodifiable({
        for (final entry in _map(json, 'answers').entries)
          entry.key:
              StopAnswer.fromJson(_asMap(entry.value, 'answers.${entry.key}')),
      }),
      revealed: Set.unmodifiable(fields.strings('revealed', minLength: 0)),
      helpUsed: Map.unmodifiable({
        for (final entry in _map(json, 'helpUsed').entries)
          entry.key: _count(entry.value, 'helpUsed.${entry.key}'),
      }),
    );
  }

  final int stopIndex;

  /// Scored stops answered, by stop id.
  final Map<String, StopAnswer> answers;

  /// Run stops whose recorded output has been revealed.
  final Set<String> revealed;

  /// Help uses spent on each stop before it was answered.
  final Map<String, int> helpUsed;

  int get score => answers.values.fold(0, (sum, answer) => sum + answer.points);

  /// Answered or revealed: help on it is free and may show the answer.
  bool isOpen(String stopId) =>
      answers.containsKey(stopId) || revealed.contains(stopId);

  int helpUsedOn(String stopId) => helpUsed[stopId] ?? 0;

  TourAttempt atStop(int index) => _copy(stopIndex: index);

  TourAttempt withAnswer(String stopId, StopAnswer answer) =>
      _copy(answers: Map.unmodifiable({...answers, stopId: answer}));

  TourAttempt withRevealed(String stopId) =>
      _copy(revealed: Set.unmodifiable({...revealed, stopId}));

  TourAttempt withHelpUsed(String stopId) => _copy(
        helpUsed:
            Map.unmodifiable({...helpUsed, stopId: helpUsedOn(stopId) + 1}),
      );

  TourAttempt _copy({
    int? stopIndex,
    Map<String, StopAnswer>? answers,
    Set<String>? revealed,
    Map<String, int>? helpUsed,
  }) =>
      TourAttempt(
        stopIndex: stopIndex ?? this.stopIndex,
        answers: answers ?? this.answers,
        revealed: revealed ?? this.revealed,
        helpUsed: helpUsed ?? this.helpUsed,
      );

  Map<String, Object?> toJson() => {
        'stopIndex': stopIndex,
        'answers': {
          for (final entry in answers.entries) entry.key: entry.value.toJson(),
        },
        'revealed': [...revealed],
        'helpUsed': {...helpUsed},
      };
}

/// Everything saved on the device about one project's tour.
class TourRecord {
  const TourRecord({
    required this.projectId,
    this.attempt,
    this.bestScore,
    this.isFinished = false,
    this.budget,
  });

  factory TourRecord.empty(String projectId) =>
      TourRecord(projectId: projectId);

  factory TourRecord.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json)..onlyKeys(_recordKeys);
    final attempt = _optionalMap(json, 'attempt');
    final budget = _optionalMap(json, 'budget');
    return TourRecord(
      projectId: fields.string('projectId'),
      attempt: attempt == null ? null : TourAttempt.fromJson(attempt),
      bestScore: fields.optionalInteger('bestScore'),
      isFinished: fields.boolean('finished'),
      budget: budget == null ? null : HelpBudget.fromJson(budget),
    );
  }

  final String projectId;

  /// The tour in progress; null before the first start and after a finish.
  final TourAttempt? attempt;
  final int? bestScore;

  /// The tour has been finished at least once.
  final bool isFinished;

  /// Null means full.
  final HelpBudget? budget;

  /// A fresh attempt with a full budget: a first start or a retake.
  TourRecord started(DateTime now) => TourRecord(
        projectId: projectId,
        attempt: const TourAttempt(),
        bestScore: bestScore,
        isFinished: isFinished,
        budget: HelpBudget.full(now),
      );

  TourRecord withAttempt(TourAttempt attempt) => TourRecord(
        projectId: projectId,
        attempt: attempt,
        bestScore: bestScore,
        isFinished: isFinished,
        budget: budget,
      );

  TourRecord withBudget(HelpBudget? budget) => TourRecord(
        projectId: projectId,
        attempt: attempt,
        bestScore: bestScore,
        isFinished: isFinished,
        budget: budget,
      );

  /// Ends the attempt with [score]: the project is done, and [score]
  /// replaces the best only when it is higher.
  TourRecord finished(int score) => TourRecord(
        projectId: projectId,
        bestScore: math.max(bestScore ?? score, score),
        isFinished: true,
        budget: budget,
      );

  Map<String, Object?> toJson() => {
        'projectId': projectId,
        'attempt': attempt?.toJson(),
        'bestScore': bestScore,
        'finished': isFinished,
        'budget': budget?.toJson(),
      };
}

Map<String, Object?>? _optionalMap(Map<String, Object?> json, String key) =>
    json[key] == null ? null : _map(json, key);

Map<String, Object?> _map(Map<String, Object?> json, String key) =>
    _asMap(json[key], key);

Map<String, Object?> _asMap(Object? value, String key) {
  if (value is! Map<String, Object?>) {
    throw FormatException('"$key" must be an object', value);
  }
  return value;
}

int _count(Object? value, String key) {
  if (value is! int || value < 0) {
    throw FormatException('"$key" must be an integer >= 0', value);
  }
  return value;
}
