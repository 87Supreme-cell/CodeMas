import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/help_budget.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/domain/models/tour_score.dart';

final _t0 = DateTime.utc(2026, 9, 29, 12);

const _right = StopAnswer(isRight: true, points: 3, choiceId: 'b');

void main() {
  group('TourAttempt', () {
    test('adds up points and knows which stops are open', () {
      final attempt = const TourAttempt()
          .withAnswer('p.a', _right)
          .withAnswer('p.b', const StopAnswer(isRight: false, points: 0))
          .withRevealed('p.run')
          .withHelpUsed('p.c')
          .withHelpUsed('p.c')
          .atStop(4);
      expect(attempt.score, 3);
      expect(attempt.isOpen('p.a'), isTrue);
      expect(attempt.isOpen('p.run'), isTrue);
      expect(attempt.isOpen('p.c'), isFalse);
      expect(attempt.helpUsedOn('p.c'), 2);
      expect(attempt.helpUsedOn('p.a'), 0);
      expect(attempt.stopIndex, 4);
    });
  });

  group('TourRecord', () {
    test('starting gives a fresh attempt and a full budget, keeping the best',
        () {
      final record =
          const TourRecord(projectId: 'p', bestScore: 6, isFinished: true)
              .started(_t0);
      expect(record.attempt!.score, 0);
      expect(record.budget!.usesAt(_t0), HelpBudget.maxUses);
      expect(record.bestScore, 6);
    });

    test('finishing marks the project done and keeps only a higher best', () {
      const base = TourRecord(projectId: 'p', attempt: TourAttempt());
      expect(base.finished(5).bestScore, 5);
      expect(base.finished(5).isFinished, isTrue);
      expect(base.finished(5).attempt, isNull);
      const withBest = TourRecord(projectId: 'p', bestScore: 8);
      expect(withBest.finished(3).bestScore, 8);
      expect(withBest.finished(9).bestScore, 9);
    });

    test('round-trips through JSON', () {
      final record = TourRecord(
        projectId: 'p',
        bestScore: 4,
        isFinished: true,
        attempt: const TourAttempt()
            .withAnswer('p.a', _right)
            .withRevealed('p.run')
            .withHelpUsed('p.b')
            .atStop(2),
        budget: HelpBudget(uses: 1, since: _t0),
      );
      final json =
          jsonDecode(jsonEncode(record.toJson())) as Map<String, Object?>;
      expect(TourRecord.fromJson(json).toJson(), record.toJson());
    });

    test('rejects an unknown key and a negative help count', () {
      expect(
        () => TourRecord.fromJson({
          'projectId': 'p',
          'finished': false,
          'score': 3,
        }),
        throwsFormatException,
      );
      expect(
        () => TourAttempt.fromJson({
          'stopIndex': 0,
          'answers': <String, Object?>{},
          'revealed': <Object?>[],
          'helpUsed': {'p.a': -1},
        }),
        throwsFormatException,
      );
    });
  });
}
