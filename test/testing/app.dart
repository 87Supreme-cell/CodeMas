import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:reading_good_code/config/dependencies.dart';
import 'package:reading_good_code/data/repositories/language/language_repository.dart';
import 'package:reading_good_code/data/repositories/lesson/lesson_repository.dart';
import 'package:reading_good_code/data/repositories/library/library_repository.dart';
import 'package:reading_good_code/data/repositories/progress/progress_repository.dart';
import 'package:reading_good_code/data/repositories/session/session_repository.dart';
import 'package:reading_good_code/data/repositories/theme/theme_repository.dart';
import 'package:reading_good_code/main.dart';
import 'package:reading_good_code/routing/router.dart';
import 'package:reading_good_code/ui/core/links/link_launcher.dart';

import 'fakes.dart';

/// The real app, router and screens, wired to fakes. Pass a fake to inspect
/// or control it; the rest get defaults.
Widget testApp({
  FakeLessonRepository? lessons,
  FakeProgressRepository? progress,
  FakeThemeRepository? theme,
  FakeSessionRepository? session,
  FakeLanguageRepository? languages,
  FakeLibraryRepository? library,
  FakeLinkLauncher? links,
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
        Provider<LinkLauncher>.value(value: links ?? FakeLinkLauncher()),
        ...appViewModels,
      ],
      child: ReadingGoodCodeApp(router: buildRouter()),
    );

/// Sets the test window to [size] in logical pixels until the test ends.
void setScreenSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
