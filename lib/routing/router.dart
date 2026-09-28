import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../domain/models/lesson.dart';
import '../ui/coming_next/widgets/coming_next_screen.dart';
import '../ui/core/view_models/session_viewmodel.dart';
import '../ui/home/view_models/home_viewmodel.dart';
import '../ui/home/widgets/home_screen.dart';
import '../ui/language_profile/view_models/language_profile_viewmodel.dart';
import '../ui/language_profile/widgets/language_profile_screen.dart';
import '../ui/lesson/view_models/lesson_viewmodel.dart';
import '../ui/lesson/widgets/lesson_screen.dart';
import '../ui/lesson_list/view_models/lesson_list_viewmodel.dart';
import '../ui/lesson_list/widgets/lesson_list_screen.dart';
import '../ui/library/view_models/guide_viewmodel.dart';
import '../ui/library/view_models/library_viewmodel.dart';
import '../ui/library/widgets/guide_screen.dart';
import '../ui/library/widgets/library_screen.dart';
import '../ui/progress/view_models/progress_viewmodel.dart';
import '../ui/progress/widgets/progress_screen.dart';
import '../ui/quiz/view_models/quiz_viewmodel.dart';
import '../ui/quiz/widgets/quiz_screen.dart';
import '../ui/recent/view_models/recent_viewmodel.dart';
import '../ui/recent/widgets/recent_screen.dart';
import '../ui/resources/view_models/resources_viewmodel.dart';
import '../ui/resources/widgets/resources_screen.dart';
import '../ui/settings/view_models/settings_viewmodel.dart';
import '../ui/settings/widgets/settings_screen.dart';
import '../ui/shell/widgets/app_shell.dart';
import 'routes.dart';

/// Where to send [location] before a language is chosen: tabs need one, so
/// they redirect to the home page. The router is only built once the saved
/// choice has loaded (see `main.dart`), so [language] is already final here.
String? languageGate({
  required CodeLanguage? language,
  required String location,
}) {
  final isOpen = location == Routes.home ||
      location.startsWith(Routes.languagePrefix) ||
      location == Routes.settings ||
      location == Routes.recent ||
      location == Routes.progress;
  return language == null && !isOpen ? Routes.home : null;
}

/// Builds each screen with a fresh view model wired to the repositories
/// provided in `config/dependencies.dart`. Build it only after [session] has
/// loaded: builders read `session.language` once, and go_router does not
/// re-run them when [session] notifies at an unchanged location.
GoRouter buildRouter({required SessionViewModel session}) => GoRouter(
      initialLocation: Routes.home,
      refreshListenable: session,
      redirect: (context, state) => languageGate(
        language: session.language,
        location: state.matchedLocation,
      ),
      routes: [
        GoRoute(
          path: Routes.home,
          builder: (context, state) => HomeScreen(
            viewModel: HomeViewModel(
              languageRepository: context.read(),
              lessonRepository: context.read(),
              progressRepository: context.read(),
              sessionRepository: context.read(),
              focus: session.language,
            ),
          ),
          routes: [
            GoRoute(
              path: Routes.languageSegment,
              builder: (context, state) => LanguageProfileScreen(
                viewModel: LanguageProfileViewModel(
                  languageId: state.pathParameters['languageId']!,
                  languageRepository: context.read(),
                ),
              ),
            ),
          ],
        ),
        GoRoute(
          path: Routes.settings,
          builder: (context, state) => SettingsScreen(
            viewModel: SettingsViewModel(
              progressRepository: context.read(),
              sessionRepository: context.read(),
            ),
          ),
        ),
        GoRoute(
          path: Routes.recent,
          builder: (context, state) => RecentScreen(
            viewModel: RecentViewModel(
              lessonRepository: context.read(),
              progressRepository: context.read(),
              sessionRepository: context.read(),
              focus: session.language,
            ),
          ),
        ),
        GoRoute(
          path: Routes.progress,
          builder: (context, state) => ProgressScreen(
            viewModel: ProgressViewModel(
              lessonRepository: context.read(),
              progressRepository: context.read(),
              language: session.language,
            ),
          ),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => AppShell(navigationShell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: Routes.learn,
                  builder: (context, state) => LessonListScreen(
                    viewModel: LessonListViewModel(
                      lessonRepository: context.read(),
                      progressRepository: context.read(),
                      focus: session.language,
                    ),
                  ),
                  routes: [
                    GoRoute(
                      path: Routes.lessonSegment,
                      builder: (context, state) => LessonScreen(
                        initialSectionId: state.uri.queryParameters['section'],
                        viewModel: LessonViewModel(
                          lessonId: state.pathParameters['lessonId']!,
                          lessonRepository: context.read(),
                          progressRepository: context.read(),
                          sessionRepository: context.read(),
                          focus: session.language,
                        ),
                      ),
                      routes: [
                        GoRoute(
                          path: Routes.quizSegment,
                          builder: (context, state) => QuizScreen(
                            viewModel: QuizViewModel(
                              lessonId: state.pathParameters['lessonId']!,
                              lessonRepository: context.read(),
                              progressRepository: context.read(),
                              focus: session.language,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: Routes.library,
                  builder: (context, state) => LibraryScreen(
                    viewModel: LibraryViewModel(
                      libraryRepository: context.read(),
                      focus: session.language,
                    ),
                  ),
                  routes: [
                    GoRoute(
                      path: Routes.guideSegment,
                      builder: (context, state) => GuideScreen(
                        viewModel: GuideViewModel(
                          guideId: state.pathParameters['guideId']!,
                          libraryRepository: context.read(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: Routes.teacher,
                  builder: (context, state) => teacherComingNext,
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: Routes.extraCredit,
                  builder: (context, state) => extraCreditComingNext,
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: Routes.resources,
                  builder: (context, state) => ResourcesScreen(
                    viewModel: ResourcesViewModel(
                      languageRepository: context.read(),
                      focus: session.language,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
