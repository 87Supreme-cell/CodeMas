import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../ui/coming_next/widgets/coming_next_screen.dart';
import '../ui/lesson/view_models/lesson_viewmodel.dart';
import '../ui/lesson/widgets/lesson_screen.dart';
import '../ui/lesson_list/view_models/lesson_list_viewmodel.dart';
import '../ui/lesson_list/widgets/lesson_list_screen.dart';
import '../ui/quiz/view_models/quiz_viewmodel.dart';
import '../ui/quiz/widgets/quiz_screen.dart';
import '../ui/shell/widgets/app_shell.dart';
import 'routes.dart';

/// Builds each screen with a fresh view model wired to the repositories
/// provided in `config/dependencies.dart`.
GoRouter buildRouter() => GoRouter(
      initialLocation: Routes.home,
      // Until the home page exists, / opens the Learn tab.
      redirect: (context, state) =>
          state.matchedLocation == Routes.home ? Routes.learn : null,
      routes: [
        GoRoute(
          path: Routes.home,
          builder: (context, state) => const SizedBox.shrink(),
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
