import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/progress/view_models/progress_viewmodel.dart';
import 'package:reading_good_code/ui/progress/widgets/progress_screen.dart';

import '../../testing/fakes.dart';
import '../../testing/tour_fakes.dart';

void main() {
  testWidgets('the summary says how many projects were toured', (tester) async {
    final viewModel = ProgressViewModel(
      lessonRepository: FakeLessonRepository(),
      progressRepository: FakeProgressRepository(),
      projectRepository: FakeProjectRepository(),
      tourProgressRepository: FakeTourProgressRepository(records: {
        'sample-project':
            const TourRecord(projectId: 'sample-project').finished(5),
      }),
      language: CodeLanguage.dart,
    );
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.build(ThemeChoice.fallback),
      home: ProgressScreen(viewModel: viewModel),
    ));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('projects-toured')), findsOneWidget);
    expect(find.text('1 of 1'), findsOneWidget);
    expect(find.text('projects toured'), findsOneWidget);
  });

  testWidgets('hides the projects toured line when there are no projects',
      (tester) async {
    final viewModel = ProgressViewModel(
      lessonRepository: FakeLessonRepository(),
      progressRepository: FakeProgressRepository(),
      projectRepository: FakeProjectRepository(projects: const []),
      tourProgressRepository: FakeTourProgressRepository(),
      language: CodeLanguage.dart,
    );
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.build(ThemeChoice.fallback),
      home: ProgressScreen(viewModel: viewModel),
    ));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('projects-toured')), findsNothing);
    expect(find.text('projects toured'), findsNothing);
  });

  testWidgets('the summary says how many tutor sessions were finished',
      (tester) async {
    final viewModel = ProgressViewModel(
      lessonRepository: FakeLessonRepository(),
      progressRepository: FakeProgressRepository(),
      teacherRepository: FakeTeacherRepository(),
      tutorSessionRepository: FakeTutorSessionRepository(finished: {'sample'}),
      language: CodeLanguage.dart,
    );
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.build(ThemeChoice.fallback),
      home: ProgressScreen(viewModel: viewModel),
    ));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('tutor-sessions')), findsOneWidget);
    expect(find.text('tutor sessions finished'), findsOneWidget);
  });

  testWidgets('hides the tutor sessions line when they fail to load',
      (tester) async {
    final viewModel = ProgressViewModel(
      lessonRepository: FakeLessonRepository(),
      progressRepository: FakeProgressRepository(),
      teacherRepository: FakeTeacherRepository(),
      tutorSessionRepository: FakeTutorSessionRepository()..failReads = true,
      language: CodeLanguage.dart,
    );
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.build(ThemeChoice.fallback),
      home: ProgressScreen(viewModel: viewModel),
    ));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('tutor-sessions')), findsNothing);
    expect(find.text('tutor sessions finished'), findsNothing);
    expect(find.byKey(const ValueKey('lessons-done')), findsOneWidget);
  });
}
