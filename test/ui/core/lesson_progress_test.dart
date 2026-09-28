import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/ui/core/lesson_progress.dart';

import '../../testing/fakes.dart';

void main() {
  test("loads each lesson's progress", () async {
    final repository = FakeProgressRepository()
      ..saved['sample'] =
          const Progress.empty('sample').withSectionViewed('sample.intro');

    final progress = await loadLessonProgress(repository, const [sampleLesson]);

    expect(progress['sample']?.sectionsViewed, {'sample.intro'});
  });

  test('treats unreadable progress as none', () async {
    final repository = FakeProgressRepository()..failReads = true;

    final progress = await loadLessonProgress(repository, const [sampleLesson]);

    expect(progress, isEmpty);
  });
}
