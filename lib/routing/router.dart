import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../ui/lesson/view_models/lesson_viewmodel.dart';
import '../ui/lesson/widgets/lesson_screen.dart';
import '../ui/lesson_list/view_models/lesson_list_viewmodel.dart';
import '../ui/lesson_list/widgets/lesson_list_screen.dart';
import '../ui/quiz/view_models/quiz_viewmodel.dart';
import '../ui/quiz/widgets/quiz_screen.dart';
import 'routes.dart';

/// Builds each screen with a fresh view model wired to the repositories
/// provided in `config/dependencies.dart`.
GoRouter buildRouter() => GoRouter(
      initialLocation: Routes.home,
      routes: [
        GoRoute(
          path: Routes.home,
          builder: (context, state) => LessonListScreen(
            viewModel: LessonListViewModel(
              lessonRepository: context.read(),
              progressRepository: context.read(),
            ),
          ),
        ),
        GoRoute(
          path: Routes.lessonPattern,
          builder: (context, state) => LessonScreen(
            viewModel: LessonViewModel(
              lessonId: state.pathParameters['lessonId']!,
              lessonRepository: context.read(),
              progressRepository: context.read(),
            ),
          ),
        ),
        GoRoute(
          path: Routes.quizPattern,
          builder: (context, state) => QuizScreen(
            viewModel: QuizViewModel(
              lessonId: state.pathParameters['lessonId']!,
              lessonRepository: context.read(),
              progressRepository: context.read(),
            ),
          ),
        ),
      ],
    );
