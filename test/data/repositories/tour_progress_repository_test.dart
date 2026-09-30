import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/repositories/tour_progress/tour_progress_repository_local.dart';
import 'package:reading_good_code/data/services/tour_progress_service.dart';
import 'package:reading_good_code/domain/models/help_budget.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/domain/models/tour_score.dart';
import 'package:reading_good_code/utils/result.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<TourProgressRepositoryLocal> _repositoryWith(
  Map<String, Object> values,
) async {
  SharedPreferences.setMockInitialValues(values);
  return TourProgressRepositoryLocal(
    service: TourProgressService(await SharedPreferences.getInstance()),
  );
}

TourRecord _read(Result<TourRecord> result) => (result as Ok<TourRecord>).value;

void main() {
  test('a tour never started has an empty record', () async {
    final repository = await _repositoryWith({});

    final record = _read(await repository.getRecord('p'));

    expect(record.toJson(), TourRecord.empty('p').toJson());
  });

  test('reads back what it saved', () async {
    final repository = await _repositoryWith({});
    final record = TourRecord(
      projectId: 'p',
      bestScore: 6,
      attempt: const TourAttempt(stopIndex: 2).withAnswer(
        'p.a',
        const StopAnswer(isRight: true, points: 3, choiceId: 'b'),
      ),
      budget: HelpBudget(uses: 1, since: DateTime.utc(2026, 9, 29)),
    );

    await repository.saveRecord(record);

    expect(_read(await repository.getRecord('p')).toJson(), record.toJson());
  });

  test('an unreadable record reads as a fresh one', () async {
    final repository = await _repositoryWith({
      'tour.p': 'not json',
      'tour.q': '{"projectId": "q"}',
    });

    expect(_read(await repository.getRecord('p')).attempt, isNull);
    expect(_read(await repository.getRecord('q')).isFinished, isFalse);
  });

  test('lists the projects whose tour was finished', () async {
    final repository = await _repositoryWith({'tour.broken': '[]'});
    await repository.saveRecord(const TourRecord(projectId: 'a').finished(4));
    await repository.saveRecord(
      const TourRecord(projectId: 'b', attempt: TourAttempt()),
    );

    final ids = await repository.finishedProjectIds();

    expect((ids as Ok<Set<String>>).value, {'a'});
  });

  test('a record saved under the wrong project key is unreadable', () async {
    final repository = await _repositoryWith({
      'tour.p': jsonEncode({'projectId': 'q'}),
    });

    final record = _read(await repository.getRecord('p'));

    expect(record.toJson(), TourRecord.empty('p').toJson());
  });

  test('a mismatched record is not reported as finished', () async {
    final repository = await _repositoryWith({
      'tour.p': jsonEncode(
        const TourRecord(projectId: 'q').finished(5).toJson(),
      ),
    });

    final ids = await repository.finishedProjectIds();

    expect((ids as Ok<Set<String>>).value, <String>{});
  });
}
