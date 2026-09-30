import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/repositories/tutor_session/tutor_session_repository_local.dart';
import 'package:reading_good_code/data/services/tutor_session_service.dart';
import 'package:reading_good_code/utils/result.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<TutorSessionRepositoryLocal> _repositoryWith(
  Map<String, Object> values,
) async {
  SharedPreferences.setMockInitialValues(values);
  return TutorSessionRepositoryLocal(
    service: TutorSessionService(await SharedPreferences.getInstance()),
  );
}

Set<String> _read(Result<Set<String>> result) =>
    (result as Ok<Set<String>>).value;

void main() {
  test('no lesson is finished before the first session ends', () async {
    final repository = await _repositoryWith({});

    expect(_read(await repository.finishedLessonIds()), <String>{});
  });

  test('reads back the lessons it marked', () async {
    final repository = await _repositoryWith({});

    await repository.markFinished('naming');
    await repository.markFinished('naming');
    await repository.markFinished('missing-values');

    expect(_read(await repository.finishedLessonIds()),
        {'naming', 'missing-values'});
  });

  test('an unreadable stored value reads as no finished sessions', () async {
    final repository = await _repositoryWith({'tutor.finished': 'not json'});

    expect(_read(await repository.finishedLessonIds()), <String>{});
  });

  test('resetAll clears every finished session', () async {
    final repository = await _repositoryWith({});
    await repository.markFinished('naming');

    final result = await repository.resetAll();

    expect(result, isA<Ok<void>>());
    expect(_read(await repository.finishedLessonIds()), <String>{});
  });
}
