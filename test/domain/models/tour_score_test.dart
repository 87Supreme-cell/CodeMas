import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/tour_score.dart';

import '../../testing/project_fixture.dart';

void main() {
  test('a right answer earns 3 minus 1 per help use, never below 1', () {
    expect(pointsFor(isRight: true, helpUsed: 0), 3);
    expect(pointsFor(isRight: true, helpUsed: 1), 2);
    expect(pointsFor(isRight: true, helpUsed: 2), 1);
    expect(pointsFor(isRight: true, helpUsed: 3), 1);
  });

  test('a wrong answer earns 0 however little help was used', () {
    expect(pointsFor(isRight: false, helpUsed: 0), 0);
  });

  test('the most a tour scores is 3 per predict and run stop', () {
    expect(maxScoreFor(sampleProject), 9);
  });

  test('StopAnswer.scored applies the points rule and round-trips', () {
    final answer = StopAnswer.scored(isRight: true, helpUsed: 1, choiceId: 'b');
    expect(answer.points, 2);
    final back = StopAnswer.fromJson(answer.toJson());
    expect((back.isRight, back.points, back.choiceId), (true, 2, 'b'));
  });
}
