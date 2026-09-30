import 'finish_line.dart';

/// The five milestones on the way to the finish line, lowest first.
enum RewardBadge {
  firstLesson(
    'first-lesson',
    'First lesson',
    'Finish any lesson with 80% or more on its quiz.',
  ),
  halfway(
    'halfway',
    'Halfway',
    'Finish half the lessons with 80% or more on their quizzes.',
  ),
  allLessons(
    'all-lessons',
    'All lessons',
    'Finish every lesson with 80% or more on its quiz.',
  ),
  tourGuide(
    'tour-guide',
    'Tour guide',
    'Score at least half the points on every Extra credit tour.',
  ),
  finished(
    'finished',
    'Finished',
    'Reach the finish line: every lesson and every tour.',
  );

  const RewardBadge(this.id, this.title, this.howToEarn);

  /// Stored in `rewards.celebrated`; never change one.
  final String id;
  final String title;
  final String howToEarn;

  bool isEarnedBy(FinishLine line) {
    final lessons = line.lessonSteps;
    final lessonsDone = lessons.where((step) => step.isDone).length;
    final tours = line.tourSteps;
    return switch (this) {
      RewardBadge.firstLesson => lessonsDone >= 1,
      RewardBadge.halfway =>
        lessonsDone >= 1 && lessonsDone * 2 >= lessons.length,
      RewardBadge.allLessons =>
        lessons.isNotEmpty && lessonsDone == lessons.length,
      RewardBadge.tourGuide =>
        tours.isNotEmpty && tours.every((step) => step.isDone),
      RewardBadge.finished => line.isFinished,
    };
  }

  static RewardBadge? byId(String id) {
    for (final badge in values) {
      if (badge.id == id) return badge;
    }
    return null;
  }
}

/// The badges [line] has earned, lowest first.
List<RewardBadge> earnedBadges(FinishLine line) =>
    List.unmodifiable(RewardBadge.values.where((b) => b.isEarnedBy(line)));
