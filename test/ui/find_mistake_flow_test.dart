// Walks a find-the-mistake lesson through the real router and screens:
// pick HTML -> Learn -> the lesson -> play a round -> the quiz.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';

import '../testing/app.dart';
import '../testing/fakes.dart';

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    100,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('an HTML learner plays a round, then takes the quiz',
      (tester) async {
    final progress = FakeProgressRepository();
    await tester.pumpWidget(testApp(
      lessons: FakeLessonRepository(lesson: sampleRoundLesson),
      progress: progress,
      languages: FakeLanguageRepository(
        profiles: const [dartProfile, htmlProfile],
      ),
    ));
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.html);

    await tester.tap(find.byKey(const ValueKey('lesson-card-spot')));
    await tester.pumpAndSettle();
    final line = find.byKey(const ValueKey('round-spot.button-line-2'));
    await _scrollTo(tester, line);
    await tester.tap(line);
    await tester.pumpAndSettle();

    expect(find.text('You found it.'), findsOneWidget);
    expect(find.text('Reviewed: a readability mistake'), findsOneWidget);
    expect(progress.saved['spot']!.sectionsViewed, contains('spot.button'));

    final quiz = find.byKey(const ValueKey('start-quiz'));
    await _scrollTo(tester, quiz);
    await tester.tap(quiz);
    await tester.pumpAndSettle();

    expect(find.text('First?'), findsOneWidget);
  });
}
