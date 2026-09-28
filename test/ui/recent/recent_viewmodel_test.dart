import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/resume_point.dart';
import 'package:reading_good_code/ui/recent/view_models/recent_viewmodel.dart';

import '../../testing/fakes.dart';

final _opened = DateTime.utc(2026, 9, 27);

ResumePoint _point(String lessonId, String sectionId) =>
    ResumePoint(lessonId: lessonId, sectionId: sectionId, updatedAt: _opened);

Future<RecentViewModel> _loaded({
  required FakeSessionRepository session,
  FakeProgressRepository? progress,
  FakeLessonRepository? lessons,
}) async {
  final viewModel = RecentViewModel(
    lessonRepository: lessons ?? FakeLessonRepository(),
    progressRepository: progress ?? FakeProgressRepository(),
    sessionRepository: session,
    focus: CodeLanguage.dart,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

void main() {
  test('lists recent lessons where they resume, with when and if done',
      () async {
    final progress = FakeProgressRepository()
      ..saved['sample'] =
          const Progress.empty('sample').markCompleted(DateTime.utc(2026));

    final viewModel = await _loaded(
      session:
          FakeSessionRepository(recent: [_point('sample', 'sample.python')]),
      progress: progress,
    );

    final item = viewModel.items.single;
    expect(item.placed.sectionId, 'sample.code');
    expect(item.openedAt, _opened);
    expect(item.isDone, isTrue);
  });

  test('drops lessons that no longer exist', () async {
    final session = FakeSessionRepository(recent: [
      _point('gone', 'gone.intro'),
      _point('sample', 'sample.intro'),
    ]);

    final viewModel = await _loaded(session: session);

    expect(viewModel.items.map((i) => i.placed.lesson.id), ['sample']);
    expect(session.recent.map((p) => p.lessonId), ['sample']);
  });

  test('is empty, and clears the list, when it cannot be read', () async {
    final session =
        FakeSessionRepository(recent: [_point('sample', 'sample.intro')])
          ..failRecentRead = true;

    final viewModel = await _loaded(session: session);

    expect(viewModel.items, isEmpty);
    expect(session.recent, isEmpty);
  });

  test('reports an error when lessons fail to load', () async {
    final viewModel = await _loaded(
      session: FakeSessionRepository(),
      lessons: FakeLessonRepository(fail: true),
    );

    expect(viewModel.load.error, isTrue);
  });

  test(
      'still lists an item, marked not done, when its progress cannot be '
      'read', () async {
    final progress = FakeProgressRepository()..failReads = true;

    final viewModel = await _loaded(
      session:
          FakeSessionRepository(recent: [_point('sample', 'sample.intro')]),
      progress: progress,
    );

    expect(viewModel.items.single.isDone, isFalse);
    expect(viewModel.load.completed, isTrue);
  });
}
