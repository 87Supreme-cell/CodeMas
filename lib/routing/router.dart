import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../domain/models/lesson.dart';
import '../ui/certificate/view_models/certificate_viewmodel.dart';
import '../ui/certificate/widgets/certificate_screen.dart';
import '../ui/core/celebrations/celebration_host.dart';
import '../ui/core/view_model_scope.dart';
import '../ui/core/view_models/celebrations_viewmodel.dart';
import '../ui/core/view_models/session_viewmodel.dart';
import '../ui/extra_credit/view_models/extra_credit_viewmodel.dart';
import '../ui/extra_credit/view_models/project_viewmodel.dart';
import '../ui/extra_credit/view_models/tour_viewmodel.dart';
import '../ui/extra_credit/widgets/extra_credit_screen.dart';
import '../ui/extra_credit/widgets/project_screen.dart';
import '../ui/extra_credit/widgets/tour_screen.dart';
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
import '../ui/teacher/view_models/teacher_viewmodel.dart';
import '../ui/teacher/view_models/tutor_session_viewmodel.dart';
import '../ui/teacher/widgets/teacher_screen.dart';
import '../ui/teacher/widgets/tutor_session_screen.dart';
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

/// A screen whose view model lives as long as the page, via
/// [ViewModelScope]. go_router keys pages by route pattern, so lesson A and
/// lesson B share a page; keying the scope by the matched location gives
/// each lesson (guide, language) its own view model, while a changed
/// `?section=` on the same lesson keeps it.
Widget scopedScreen<T extends Object>(
  GoRouterState state, {
  required T Function(BuildContext context) create,
  required Widget Function(BuildContext context, T viewModel) builder,
}) =>
    ViewModelScope<T>(
      key: ValueKey(state.matchedLocation),
      create: create,
      builder: builder,
    );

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
          builder: (context, state) => scopedScreen(
            state,
            create: (context) => HomeViewModel(
              languageRepository: context.read(),
              lessonRepository: context.read(),
              progressRepository: context.read(),
              sessionRepository: context.read(),
              projectRepository: context.read(),
              tourProgressRepository: context.read(),
              focus: session.language,
            ),
            builder: (context, viewModel) => HomeScreen(
              viewModel: viewModel,
            ),
          ),
          routes: [
            GoRoute(
              path: Routes.languageSegment,
              builder: (context, state) => scopedScreen(
                state,
                create: (context) => LanguageProfileViewModel(
                  languageId: state.pathParameters['languageId']!,
                  languageRepository: context.read(),
                ),
                builder: (context, viewModel) => LanguageProfileScreen(
                  viewModel: viewModel,
                ),
              ),
            ),
          ],
        ),
        GoRoute(
          path: Routes.settings,
          builder: (context, state) => scopedScreen(
            state,
            create: (context) => SettingsViewModel(
              progressRepository: context.read(),
              sessionRepository: context.read(),
              tutorSessionRepository: context.read(),
              aiProviderRepository: context.read(),
              ggufRepository: context.read(),
              rewardsRepository: context.read(),
            ),
            builder: (context, viewModel) => SettingsScreen(
              viewModel: viewModel,
            ),
          ),
        ),
        GoRoute(
          path: Routes.recent,
          builder: (context, state) => scopedScreen(
            state,
            create: (context) => RecentViewModel(
              lessonRepository: context.read(),
              progressRepository: context.read(),
              sessionRepository: context.read(),
              focus: session.language,
            ),
            builder: (context, viewModel) => RecentScreen(
              viewModel: viewModel,
            ),
          ),
        ),
        GoRoute(
          path: Routes.progress,
          builder: (context, state) => scopedScreen(
            state,
            create: (context) => ProgressViewModel(
              lessonRepository: context.read(),
              progressRepository: context.read(),
              projectRepository: context.read(),
              tourProgressRepository: context.read(),
              teacherRepository: context.read(),
              tutorSessionRepository: context.read(),
              language: session.language,
            ),
            builder: (context, viewModel) => ProgressScreen(
              viewModel: viewModel,
            ),
          ),
        ),
        GoRoute(
          path: Routes.finished,
          builder: (context, state) => scopedScreen(
            state,
            create: (context) => CertificateViewModel(
              lessonRepository: context.read(),
              progressRepository: context.read(),
              projectRepository: context.read(),
              tourProgressRepository: context.read(),
              appConfigRepository: context.read(),
              language: session.language,
            ),
            builder: (context, viewModel) => CertificateScreen(
              viewModel: viewModel,
            ),
          ),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) =>
              CelebrationHost(child: AppShell(navigationShell: shell)),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: Routes.learn,
                  builder: (context, state) => scopedScreen(
                    state,
                    create: (context) => LessonListViewModel(
                      lessonRepository: context.read(),
                      progressRepository: context.read(),
                      focus: session.language,
                    ),
                    builder: (context, viewModel) => LessonListScreen(
                      viewModel: viewModel,
                    ),
                  ),
                  routes: [
                    GoRoute(
                      path: Routes.lessonSegment,
                      builder: (context, state) => scopedScreen(
                        state,
                        create: (context) => LessonViewModel(
                          lessonId: state.pathParameters['lessonId']!,
                          lessonRepository: context.read(),
                          progressRepository: context.read(),
                          sessionRepository: context.read(),
                          teacherRepository: context.read(),
                          aiTeacherRepository: context.read(),
                          focus: session.language,
                        ),
                        builder: (context, viewModel) => LessonScreen(
                          initialSectionId:
                              state.uri.queryParameters['section'],
                          initialJump: state.uri.queryParameters['jump'],
                          viewModel: viewModel,
                        ),
                      ),
                      routes: [
                        GoRoute(
                          path: Routes.quizSegment,
                          builder: (context, state) => scopedScreen(
                            state,
                            create: (context) => QuizViewModel(
                              lessonId: state.pathParameters['lessonId']!,
                              lessonRepository: context.read(),
                              progressRepository: context.read(),
                              teacherRepository: context.read(),
                              focus: session.language,
                              celebrations:
                                  context.read<CelebrationsViewModel>(),
                            ),
                            builder: (context, viewModel) => QuizScreen(
                              viewModel: viewModel,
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
                  builder: (context, state) => scopedScreen(
                    state,
                    create: (context) => LibraryViewModel(
                      libraryRepository: context.read(),
                      focus: session.language,
                    ),
                    builder: (context, viewModel) => LibraryScreen(
                      viewModel: viewModel,
                    ),
                  ),
                  routes: [
                    GoRoute(
                      path: Routes.guideSegment,
                      builder: (context, state) => scopedScreen(
                        state,
                        create: (context) => GuideViewModel(
                          guideId: state.pathParameters['guideId']!,
                          libraryRepository: context.read(),
                        ),
                        builder: (context, viewModel) => GuideScreen(
                          viewModel: viewModel,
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
                  builder: (context, state) => scopedScreen(
                    state,
                    create: (context) => TeacherViewModel(
                      lessonRepository: context.read(),
                      teacherRepository: context.read(),
                      tutorSessionRepository: context.read(),
                      focus: session.language,
                    ),
                    builder: (context, viewModel) => TeacherScreen(
                      viewModel: viewModel,
                    ),
                  ),
                  routes: [
                    GoRoute(
                      path: Routes.tutorSessionSegment,
                      builder: (context, state) => scopedScreen(
                        state,
                        create: (context) => TutorSessionViewModel(
                          lessonId: state.pathParameters['lessonId']!,
                          lessonRepository: context.read(),
                          teacherRepository: context.read(),
                          tutorSessionRepository: context.read(),
                          focus: session.language,
                          celebrations: context.read<CelebrationsViewModel>(),
                        ),
                        builder: (context, viewModel) => TutorSessionScreen(
                          viewModel: viewModel,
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
                  path: Routes.extraCredit,
                  builder: (context, state) => scopedScreen(
                    state,
                    create: (context) => ExtraCreditViewModel(
                      projectRepository: context.read(),
                      tourProgressRepository: context.read(),
                      focus: session.language,
                    ),
                    builder: (context, viewModel) => ExtraCreditScreen(
                      viewModel: viewModel,
                    ),
                  ),
                  routes: [
                    GoRoute(
                      path: Routes.projectSegment,
                      builder: (context, state) => scopedScreen(
                        state,
                        create: (context) => ProjectViewModel(
                          projectId: state.pathParameters['projectId']!,
                          projectRepository: context.read(),
                          tourProgressRepository: context.read(),
                        ),
                        builder: (context, viewModel) => ProjectScreen(
                          viewModel: viewModel,
                        ),
                      ),
                      routes: [
                        GoRoute(
                          path: Routes.tourSegment,
                          builder: (context, state) => scopedScreen(
                            state,
                            create: (context) => TourViewModel(
                              projectId: state.pathParameters['projectId']!,
                              projectRepository: context.read(),
                              tourProgressRepository: context.read(),
                              aiTeacherRepository: context.read(),
                              celebrations:
                                  context.read<CelebrationsViewModel>(),
                              language: session.language,
                            ),
                            builder: (context, viewModel) => TourScreen(
                              viewModel: viewModel,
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
                  path: Routes.resources,
                  builder: (context, state) => scopedScreen(
                    state,
                    create: (context) => ResourcesViewModel(
                      languageRepository: context.read(),
                      focus: session.language,
                    ),
                    builder: (context, viewModel) => ResourcesScreen(
                      viewModel: viewModel,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
