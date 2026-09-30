import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/badge.dart';
import 'package:reading_good_code/domain/models/finish_line.dart';

FinishLine _line({
  required int lessonsDone,
  required int lessons,
  int toursDone = 0,
  int tours = 0,
}) =>
    FinishLine([
      for (var i = 0; i < lessons; i++)
        FinishStep(
          kind: FinishStepKind.lesson,
          id: 'lesson-$i',
          title: 'Lesson $i',
          isDone: i < lessonsDone,
        ),
      for (var i = 0; i < tours; i++)
        FinishStep(
          kind: FinishStepKind.tour,
          id: 'tour-$i',
          title: 'Tour $i',
          isDone: i < toursDone,
        ),
    ]);

void main() {
  test('five badges, in order, with their ids and titles', () {
    expect(RewardBadge.values.map((b) => b.id), [
      'first-lesson',
      'halfway',
      'all-lessons',
      'tour-guide',
      'finished',
    ]);
    expect(RewardBadge.values.map((b) => b.title), [
      'First lesson',
      'Halfway',
      'All lessons',
      'Tour guide',
      'Finished',
    ]);
    expect(RewardBadge.values.every((b) => b.howToEarn.isNotEmpty), isTrue);
    expect(RewardBadge.byId('halfway'), RewardBadge.halfway);
    expect(RewardBadge.byId('nope'), isNull);
  });

  test('nothing is earned at the start', () {
    expect(earnedBadges(_line(lessonsDone: 0, lessons: 4, tours: 2)), isEmpty);
  });

  test('First lesson, then Halfway at half the lessons', () {
    expect(earnedBadges(_line(lessonsDone: 1, lessons: 4, tours: 2)),
        [RewardBadge.firstLesson]);
    expect(earnedBadges(_line(lessonsDone: 1, lessons: 3)),
        [RewardBadge.firstLesson]);
    expect(earnedBadges(_line(lessonsDone: 2, lessons: 4, tours: 2)),
        [RewardBadge.firstLesson, RewardBadge.halfway]);
  });

  test('All lessons does not need the tours', () {
    expect(earnedBadges(_line(lessonsDone: 4, lessons: 4, tours: 2)), [
      RewardBadge.firstLesson,
      RewardBadge.halfway,
      RewardBadge.allLessons,
    ]);
  });

  test('Tour guide needs every tour, and no lesson', () {
    expect(
      earnedBadges(_line(lessonsDone: 0, lessons: 4, toursDone: 2, tours: 2)),
      [RewardBadge.tourGuide],
    );
    expect(
      earnedBadges(_line(lessonsDone: 0, lessons: 4, toursDone: 1, tours: 2)),
      isEmpty,
    );
  });

  test('Finished at the finish line, with every other badge', () {
    expect(
      earnedBadges(_line(lessonsDone: 4, lessons: 4, toursDone: 2, tours: 2)),
      RewardBadge.values,
    );
  });
}
