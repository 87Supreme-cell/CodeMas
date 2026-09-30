import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration_host.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/core/view_models/celebrations_viewmodel.dart';

import '../../testing/fakes.dart';
import '../../testing/reward_fakes.dart';
import '../../testing/tour_fakes.dart';

void main() {
  testWidgets('a celebration pending before the host mounts shows on mount',
      (tester) async {
    final celebrations = CelebrationsViewModel(
      rewardsRepository: FakeRewardsRepository(
          celebrated: {'first-lesson', 'halfway', 'all-lessons'}),
      lessonRepository: FakeLessonRepository(),
      progressRepository: FakeProgressRepository()
        ..saved['sample'] = completedProgress('sample', quizScore: 2),
      projectRepository: FakeProjectRepository(),
      tourProgressRepository: FakeTourProgressRepository(),
    );
    addTearDown(celebrations.dispose);
    await celebrations.celebrate(
        event: RewardEvent.lessonCompleted, language: CodeLanguage.dart);
    expect(celebrations.pending, isNotNull);

    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: celebrations,
      child: MaterialApp(
        theme: AppTheme.build(ThemeChoice.fallback),
        home: const CelebrationHost(child: Scaffold(body: Text('A tab'))),
      ),
    ));
    await tester.pump();

    expect(find.text('Lesson complete!'), findsOneWidget);
    expect(celebrations.pending, isNull);
  });
}
