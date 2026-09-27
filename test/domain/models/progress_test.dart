import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/progress.dart';

void main() {
  group('Progress', () {
    test('starts empty for a lesson', () {
      const progress = Progress.empty('missing-values');

      expect(progress.sectionsViewed, isEmpty);
      expect(progress.quizBestScore, isNull);
      expect(progress.quizAttempts, 0);
      expect(progress.completedAt, isNull);
    });

    test('round-trips through JSON with an ISO-8601 UTC date', () {
      final progress = Progress(
        lessonId: 'missing-values',
        sectionsViewed: const {'missing-values.intro'},
        quizBestScore: 4,
        quizAttempts: 2,
        completedAt: DateTime.utc(2026, 1, 1),
      );

      final json = progress.toJson();
      final restored = Progress.fromJson(json);

      expect(json['completedAt'], '2026-01-01T00:00:00.000Z');
      expect(restored, progress);
    });

    test('withSectionViewed returns a new object and leaves the original', () {
      const original = Progress.empty('missing-values');

      final updated = original.withSectionViewed('missing-values.intro');

      expect(original.sectionsViewed, isEmpty);
      expect(updated.sectionsViewed, {'missing-values.intro'});
    });

    test('withQuizAttempt keeps the best score and counts attempts', () {
      const original = Progress.empty('missing-values');

      final updated = original.withQuizAttempt(4).withQuizAttempt(2);

      expect(updated.quizBestScore, 4);
      expect(updated.quizAttempts, 2);
    });

    test('markCompleted sets completedAt only the first time', () {
      final first = DateTime.utc(2026, 1, 1);
      final second = DateTime.utc(2026, 2, 1);

      final progress = const Progress.empty('missing-values')
          .markCompleted(first)
          .markCompleted(second);

      expect(progress.completedAt, first);
    });

    test('fromJson throws FormatException for a negative attempt count', () {
      expect(
        () => Progress.fromJson(const {
          'lessonId': 'missing-values',
          'sectionsViewed': <String>[],
          'quizBestScore': null,
          'quizAttempts': -1,
          'completedAt': null,
        }),
        throwsFormatException,
      );
    });
  });
}
