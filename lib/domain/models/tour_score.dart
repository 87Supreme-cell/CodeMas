import 'dart:math' as math;

import 'json_fields.dart';
import 'project.dart';

/// Points for a predict stop answered right first time, or a run stop
/// marked "I got it", with no help used on it.
const int maxStopPoints = 3;
const int _minRightPoints = 1;
const Set<String> _answerKeys = {'isRight', 'points', 'choiceId'};

/// Right: 3, minus 1 per help use on that stop, minimum 1. Wrong: 0.
int pointsFor({required bool isRight, required int helpUsed}) =>
    isRight ? math.max(_minRightPoints, maxStopPoints - helpUsed) : 0;

/// The most [project]'s tour can score. Read stops don't score.
int maxScoreFor(Project project) =>
    project.tour.where((stop) => stop.isScored).length * maxStopPoints;

/// How the learner answered one scored stop.
class StopAnswer {
  const StopAnswer({
    required this.isRight,
    required this.points,
    this.choiceId,
  });

  factory StopAnswer.scored({
    required bool isRight,
    required int helpUsed,
    String? choiceId,
  }) =>
      StopAnswer(
        isRight: isRight,
        points: pointsFor(isRight: isRight, helpUsed: helpUsed),
        choiceId: choiceId,
      );

  factory StopAnswer.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json)..onlyKeys(_answerKeys);
    return StopAnswer(
      isRight: fields.boolean('isRight'),
      points: fields.integer('points'),
      choiceId: fields.optionalString('choiceId'),
    );
  }

  final bool isRight;
  final int points;

  /// The choice picked, for a predict stop.
  final String? choiceId;

  Map<String, Object?> toJson() => {
        'isRight': isRight,
        'points': points,
        if (choiceId != null) 'choiceId': choiceId,
      };
}
