import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/badge.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration.dart';

void main() {
  test('each event has its celebration', () {
    final lesson = Celebration.forEvent(RewardEvent.lessonCompleted);
    expect(lesson.style, CelebrationStyle.overlay);
    expect(lesson.title, 'Lesson complete!');

    final tour = Celebration.forEvent(RewardEvent.tourCompleted);
    expect(tour.style, CelebrationStyle.overlay);
    expect(tour.title, 'Tour complete!');

    final quiz = Celebration.forEvent(RewardEvent.quizPassed);
    expect(quiz.style, CelebrationStyle.toast);
    expect(quiz.title, 'Quiz passed');

    final session = Celebration.forEvent(RewardEvent.tutorSessionFinished);
    expect(session.style, CelebrationStyle.toast);
    expect(session.title, 'Session finished');
  });

  test('a new badge takes the place of the lesson overlay', () {
    final celebration = decideCelebration(
      event: RewardEvent.lessonCompleted,
      newBadges: [RewardBadge.firstLesson, RewardBadge.halfway],
      isOn: true,
    )!;

    expect(celebration.style, CelebrationStyle.overlay);
    expect(celebration.title, 'Badge: Halfway');
    expect(celebration.badge, RewardBadge.halfway);
    expect(celebration.actionLabel, isNull);
  });

  test('the highest new badge wins; Finished links to the certificate', () {
    final celebration = decideCelebration(
      event: RewardEvent.tourCompleted,
      newBadges: [RewardBadge.finished, RewardBadge.tourGuide],
      isOn: true,
    )!;

    expect(celebration.title, 'Badge: Finished');
    expect(celebration.actionLabel, 'View certificate');
  });

  test('without a new badge the event celebrates; with neither, nothing', () {
    expect(
      decideCelebration(
        event: RewardEvent.quizPassed,
        newBadges: const [],
        isOn: true,
      )!
          .title,
      'Quiz passed',
    );
    expect(decideCelebration(newBadges: const [], isOn: true), isNull);
  });

  test('switched off, nothing celebrates', () {
    expect(
      decideCelebration(
        event: RewardEvent.lessonCompleted,
        newBadges: [RewardBadge.finished],
        isOn: false,
      ),
      isNull,
    );
  });
}
