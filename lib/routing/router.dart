import 'package:flutter/material.dart';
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
import '../ui/quiz/view_models/quiz_viewmodel.dart';
import '../ui/quiz/widgets/quiz_screen.dart';
import '../ui/shell/widgets/app_shell.dart';
import 'routes.dart';

/// Where to send [location] before a language is chosen: tabs need one, so
/// they redirect to the home page. Waits for the saved choice to load.
String? languageGate({
  required bool isLoaded,
  required CodeLanguage? language,
  required String location,
}) {
  final isOpen = location == Routes.home ||
      location.startsWith('/language/') ||
      location == Routes.settings;
  return isLoaded && language == null && !isOpen ? Routes.home : null;
}

/// Builds each screen with a fresh view model wired to the repositories
/// provided in `config/dependencies.dart`.
GoRouter buildRouter({required SessionViewModel session}) => GoRouter(
      initialLocation: Routes.home,
      refreshListenable: session,
      redirect: (context, state) => languageGate(
        isLoaded: session.isLoaded,
        language: session.language,
        location: state.matchedLocation,
      ),
      routes: [
        GoRoute(
          path: Routes.home,
          // R1: wait for the saved language to load before building the home
          // page. Otherwise a returning learner's Resume card can be
          // computed before the saved language loads, giving the wrong
          // section count and no language label.
          //
          // GoRouter only re-invokes a route's builder when the matched
          // route list changes; going from loading to loaded doesn't change
          // the matched location ("/"), so `refreshListenable` alone won't
          // re-run this builder. Listening to `session` directly inside the
          // built widget reacts to that transition regardless.
          builder: (context, state) => ListenableBuilder(
            listenable: session,
            builder: (context, _) => session.isLoaded
                ? HomeScreen(
                    viewModel: HomeViewModel(
                      languageRepository: context.read(),
                      lessonRepository: context.read(),
                      sessionRepository: context.read(),
                      focus: session.language,
                    ),
                  )
                : const Center(child: CircularProgressIndicator()),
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
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) =>
              AppShell(navigationShell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: Routes.learn,
                  builder: (context, state) => LessonListScreen(
                    viewModel: LessonListViewModel(
                      lessonRepository: context.read(),
                      progressRepository: context.read(),
                    ),
                  ),
                  routes: [
                    GoRoute(
                      path: Routes.lessonSegment,
                      builder: (context, state) => LessonScreen(
                        viewModel: LessonViewModel(
                          lessonId: state.pathParameters['lessonId']!,
                          lessonRepository: context.read(),
                          progressRepository: context.read(),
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
                  builder: (context, state) => const ComingNextScreen(
                    title: 'Library',
                    icon: Icons.menu_book_outlined,
                    headline: 'Guides for your language',
                    points: ['Cheat sheets and reading keys for each language'],
                  ),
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
                  builder: (context, state) => const ComingNextScreen(
                    title: 'Resources',
                    icon: Icons.public_outlined,
                    headline: 'Official homes of every language',
                    points: ['Links to official sites and organisations'],
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
