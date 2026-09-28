import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/repositories/session/session_repository_local.dart';
import 'package:reading_good_code/data/services/session_service.dart';
import 'package:reading_good_code/domain/models/resume_point.dart';
import 'package:reading_good_code/utils/result.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SessionRepositoryLocal> _repositoryWith(
    Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return SessionRepositoryLocal(
    sessionService: SessionService(await SharedPreferences.getInstance()),
  );
}

ResumePoint _point(String lessonId) => ResumePoint(
      lessonId: lessonId,
      sectionId: '$lessonId.intro',
      updatedAt: DateTime.utc(2026, 9, 28),
    );

Future<List<String>> _lessonIds(SessionRepositoryLocal repository) async => [
      for (final p
          in ((await repository.getRecent()) as Ok<List<ResumePoint>>).value)
        p.lessonId,
    ];

void main() {
  test('saving a resume point puts that lesson first', () async {
    final repository = await _repositoryWith({});

    await repository.saveResumePoint(_point('a'));
    await repository.saveResumePoint(_point('b'));
    await repository.saveResumePoint(_point('a'));

    expect(await _lessonIds(repository), ['a', 'b']);
  });

  test('removes one lesson, and clears them all', () async {
    final repository = await _repositoryWith({});
    await repository.saveResumePoint(_point('a'));
    await repository.saveResumePoint(_point('b'));

    await repository.removeRecent('a');
    expect(await _lessonIds(repository), ['b']);

    await repository.clearRecent();
    expect(await _lessonIds(repository), isEmpty);
  });

  test('saving over an unreadable list starts a fresh one', () async {
    final repository = await _repositoryWith({'session.recent': '{not json'});

    await repository.saveResumePoint(_point('a'));

    expect(await _lessonIds(repository), ['a']);
  });
}
