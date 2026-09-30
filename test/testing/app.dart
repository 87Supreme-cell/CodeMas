import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:reading_good_code/config/dependencies.dart';
import 'package:reading_good_code/data/repositories/ai_provider/ai_provider_repository.dart';
import 'package:reading_good_code/data/repositories/ai_teacher/ai_teacher_repository.dart';
import 'package:reading_good_code/data/repositories/app_config/app_config_repository.dart';
import 'package:reading_good_code/data/repositories/gguf/gguf_repository.dart';
import 'package:reading_good_code/data/repositories/language/language_repository.dart';
import 'package:reading_good_code/data/repositories/lesson/lesson_repository.dart';
import 'package:reading_good_code/data/repositories/library/library_repository.dart';
import 'package:reading_good_code/data/repositories/progress/progress_repository.dart';
import 'package:reading_good_code/data/repositories/project/project_repository.dart';
import 'package:reading_good_code/data/repositories/rewards/rewards_repository.dart';
import 'package:reading_good_code/data/repositories/session/session_repository.dart';
import 'package:reading_good_code/data/repositories/teacher/teacher_repository.dart';
import 'package:reading_good_code/data/repositories/theme/theme_repository.dart';
import 'package:reading_good_code/data/repositories/tour_progress/tour_progress_repository.dart';
import 'package:reading_good_code/data/repositories/tutor_session/tutor_session_repository.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/main.dart';
import 'package:reading_good_code/ui/core/links/link_launcher.dart';

import 'fakes.dart';
import 'reward_fakes.dart';
import 'tour_fakes.dart';

/// The real app, router and screens, wired to fakes. Pass a fake to inspect
/// or control it; the rest get defaults.
Widget testApp({
  FakeLessonRepository? lessons,
  FakeProgressRepository? progress,
  FakeThemeRepository? theme,
  FakeSessionRepository? session,
  FakeLanguageRepository? languages,
  FakeLibraryRepository? library,
  FakeTeacherRepository? teacher,
  FakeLinkLauncher? links,
  FakeAiProviderRepository? aiProviders,
  FakeAiTeacherRepository? aiTeacher,
  FakeGgufRepository? gguf,
  FakeProjectRepository? projects,
  FakeTourProgressRepository? tours,
  FakeTutorSessionRepository? tutorSessions,
  FakeRewardsRepository? rewards,
  FakeAppConfigRepository? appConfig,
  Duration minSplash = Duration.zero,
}) =>
    MultiProvider(
      providers: [
        Provider<LessonRepository>.value(
            value: lessons ?? FakeLessonRepository()),
        Provider<ProgressRepository>.value(
            value: progress ?? FakeProgressRepository()),
        Provider<ThemeRepository>.value(value: theme ?? FakeThemeRepository()),
        Provider<SessionRepository>.value(
            value: session ?? FakeSessionRepository()),
        Provider<LanguageRepository>.value(
            value: languages ?? FakeLanguageRepository()),
        Provider<LibraryRepository>.value(
            value: library ?? FakeLibraryRepository()),
        Provider<TeacherRepository>.value(
            value: teacher ?? FakeTeacherRepository()),
        Provider<LinkLauncher>.value(value: links ?? FakeLinkLauncher()),
        Provider<AiProviderRepository>.value(
            value: aiProviders ?? FakeAiProviderRepository()),
        Provider<AiTeacherRepository>.value(
            value: aiTeacher ?? FakeAiTeacherRepository()),
        Provider<GgufRepository>.value(value: gguf ?? FakeGgufRepository()),
        Provider<ProjectRepository>.value(
            value: projects ?? FakeProjectRepository()),
        Provider<TourProgressRepository>.value(
            value: tours ?? FakeTourProgressRepository()),
        Provider<TutorSessionRepository>.value(
            value: tutorSessions ?? FakeTutorSessionRepository()),
        // Celebrations are off unless a test turns them on, so the flows
        // written before them run unchanged.
        Provider<RewardsRepository>.value(
            value: rewards ?? FakeRewardsRepository(isOn: false)),
        Provider<AppConfigRepository>.value(
            value: appConfig ?? FakeAppConfigRepository()),
        ...appViewModels,
      ],
      child: ReadingGoodCodeApp(minSplash: minSplash),
    );

/// Sets the test window to [size] in logical pixels until the test ends.
void setScreenSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// From the home page: pick [language], then confirm on its profile page.
Future<void> startLearning(WidgetTester tester, CodeLanguage language) async {
  final card = find.byKey(ValueKey('language-card-${language.name}'));
  await tester.ensureVisible(card);
  await tester.pumpAndSettle();
  await tester.tap(card);
  await tester.pumpAndSettle();
  final start = find.byKey(const ValueKey('start-learning'));
  await tester.ensureVisible(start);
  await tester.pumpAndSettle();
  await tester.tap(start);
  await tester.pumpAndSettle();
}
