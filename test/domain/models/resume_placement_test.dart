import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/resume_placement.dart';
import 'package:reading_good_code/domain/models/resume_point.dart';

import '../../testing/fakes.dart';

ResumePoint _pointAt(String sectionId, {String lessonId = 'sample'}) =>
    ResumePoint(
      lessonId: lessonId,
      sectionId: sectionId,
      updatedAt: DateTime.utc(2026),
    );

void main() {
  const lessons = [sampleLesson];

  test('places a point among the focused sections', () {
    final placed =
        placeResume(_pointAt('sample.code'), lessons, CodeLanguage.dart)
            as PlacedResume;

    expect(placed.lesson.id, 'sample');
    expect(placed.sectionId, 'sample.code');
    expect(placed.sectionNumber, 2);
    expect(placed.sectionCount, 2);
  });

  test('moves a folded section back to the nearest focused one', () {
    final placed =
        placeResume(_pointAt('sample.python'), lessons, CodeLanguage.dart)
            as PlacedResume;

    expect(placed.sectionId, 'sample.code');
    expect(placed.sectionNumber, 2);
  });

  test('moves a folded first section to the first focused one', () {
    final lesson = Lesson(
      id: 'sample',
      order: 1,
      title: 'Sample lesson',
      summary: 'Python first.',
      quizId: 'sample',
      sections: [sampleLesson.sections[2], ...sampleLesson.sections.take(2)],
    );

    final placed =
        placeResume(_pointAt('sample.python'), [lesson], CodeLanguage.dart)
            as PlacedResume;

    expect(placed.sectionId, 'sample.intro');
    expect(placed.sectionNumber, 1);
  });

  test('reports a point whose lesson or section is gone', () {
    expect(placeResume(_pointAt('x.intro', lessonId: 'x'), lessons, null),
        isA<ResumeGone>());
    expect(
        placeResume(_pointAt('sample.gone'), lessons, null), isA<ResumeGone>());
  });

  test('hides a lesson with no sections for the focus', () {
    const lesson = Lesson(
      id: 'py',
      order: 1,
      title: 'Python only',
      summary: 'Only a good Python version.',
      quizId: 'py',
      sections: [
        Section(
          id: 'py.good',
          kind: SectionKind.code,
          title: 'Python',
          body: 'Good.',
          code: CodeExample(
            language: CodeLanguage.python,
            variant: CodeVariant.good,
            source: "print('hi')",
            expectedOutput: 'hi\n',
            explanation: 'Prints hi.',
          ),
        ),
      ],
    );

    expect(
      placeResume(
          _pointAt('py.good', lessonId: 'py'), [lesson], CodeLanguage.dart),
      isA<ResumeHidden>(),
    );
  });

  test('places a list in order and names the lessons that are gone', () {
    final result = placeRecent(
      [_pointAt('sample.intro'), _pointAt('x.intro', lessonId: 'x')],
      lessons,
      CodeLanguage.dart,
    );

    expect(result.placed.map((r) => r.placed.sectionId), ['sample.intro']);
    expect(result.goneLessonIds, ['x']);
  });
}
