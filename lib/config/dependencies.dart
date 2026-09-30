import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/repositories/ai_provider/ai_provider_repository.dart';
import '../data/repositories/ai_provider/ai_provider_repository_local.dart';
import '../data/repositories/ai_teacher/ai_teacher_repository.dart';
import '../data/repositories/ai_teacher/ai_teacher_repository_local.dart';
import '../data/repositories/app_config/app_config_repository.dart';
import '../data/repositories/app_config/app_config_repository_local.dart';
import '../data/repositories/gguf/gguf_repository.dart';
import '../data/repositories/gguf/gguf_repository_remote.dart';
import '../data/repositories/language/language_repository.dart';
import '../data/repositories/language/language_repository_local.dart';
import '../data/repositories/lesson/lesson_repository.dart';
import '../data/repositories/lesson/lesson_repository_local.dart';
import '../data/repositories/library/library_repository.dart';
import '../data/repositories/library/library_repository_local.dart';
import '../data/repositories/progress/progress_repository.dart';
import '../data/repositories/progress/progress_repository_local.dart';
import '../data/repositories/project/project_repository.dart';
import '../data/repositories/project/project_repository_local.dart';
import '../data/repositories/rewards/rewards_repository.dart';
import '../data/repositories/rewards/rewards_repository_local.dart';
import '../data/repositories/session/session_repository.dart';
import '../data/repositories/session/session_repository_local.dart';
import '../data/repositories/teacher/teacher_repository.dart';
import '../data/repositories/teacher/teacher_repository_local.dart';
import '../data/repositories/theme/theme_repository.dart';
import '../data/repositories/theme/theme_repository_local.dart';
import '../data/repositories/tour_progress/tour_progress_repository.dart';
import '../data/repositories/tour_progress/tour_progress_repository_local.dart';
import '../data/repositories/tutor_session/tutor_session_repository.dart';
import '../data/repositories/tutor_session/tutor_session_repository_local.dart';
import '../data/services/ai/ai_provider_service.dart';
import '../data/services/ai/chat_client_factory.dart';
import '../data/services/ai/http_client.dart';
import '../data/services/ai/hugging_face_gguf_service.dart';
import '../data/services/content_service.dart';
import '../data/services/progress_service.dart';
import '../data/services/project_file_service.dart';
import '../data/services/rewards_service.dart';
import '../data/services/session_service.dart';
import '../data/services/theme_service.dart';
import '../data/services/tour_progress_service.dart';
import '../data/services/tutor_session_service.dart';
import '../ui/core/links/link_launcher.dart';
import '../ui/core/view_models/celebrations_viewmodel.dart';
import '../ui/core/view_models/session_viewmodel.dart';
import '../ui/core/view_models/theme_viewmodel.dart';

/// Providers for the offline app: bundled content and on-device progress.
///
/// Widgets never read these directly; the router hands repositories to
/// view models. Tests swap in fakes by providing the repository interfaces.
List<SingleChildWidget> providersLocal({
  required SharedPreferences preferences,
  AssetBundle? bundle,
}) =>
    [
      Provider(create: (_) => ContentService(bundle ?? rootBundle)),
      Provider(create: (_) => ProgressService(preferences)),
      Provider(create: (_) => ThemeService(preferences)),
      Provider(create: (_) => SessionService(preferences)),
      Provider(create: (_) => TourProgressService(preferences)),
      Provider(create: (_) => TutorSessionService(preferences)),
      Provider(create: (_) => RewardsService(preferences)),
      Provider(create: (_) => ChatClientFactory()),
      Provider(create: (_) => AiProviderService(preferences)),
      Provider(create: (_) => HuggingFaceGgufService(createHttpClient())),
      Provider(create: (_) => ProjectFileService(createHttpClient())),
      Provider<LessonRepository>(
        create: (context) =>
            LessonRepositoryLocal(contentService: context.read()),
      ),
      Provider<ProgressRepository>(
        create: (context) =>
            ProgressRepositoryLocal(progressService: context.read()),
      ),
      Provider<ThemeRepository>(
        create: (context) => ThemeRepositoryLocal(themeService: context.read()),
      ),
      Provider<LanguageRepository>(
        create: (context) =>
            LanguageRepositoryLocal(contentService: context.read()),
      ),
      Provider<LibraryRepository>(
        create: (context) =>
            LibraryRepositoryLocal(contentService: context.read()),
      ),
      Provider<ProjectRepository>(
        create: (context) => ProjectRepositoryLocal(
          contentService: context.read(),
          fileService: context.read(),
        ),
      ),
      Provider<TourProgressRepository>(
        create: (context) =>
            TourProgressRepositoryLocal(service: context.read()),
      ),
      Provider<TutorSessionRepository>(
        create: (context) =>
            TutorSessionRepositoryLocal(service: context.read()),
      ),
      Provider<RewardsRepository>(
        create: (context) => RewardsRepositoryLocal(service: context.read()),
      ),
      Provider<AppConfigRepository>(
        create: (context) =>
            AppConfigRepositoryLocal(contentService: context.read()),
      ),
      Provider<TeacherRepository>(
        create: (context) =>
            TeacherRepositoryLocal(contentService: context.read()),
      ),
      Provider<AiProviderRepository>(
        create: (context) => AiProviderRepositoryLocal(
          service: context.read(),
          clients: context.read(),
        ),
      ),
      Provider<AiTeacherRepository>(
        create: (context) => AiTeacherRepositoryLocal(
          providers: context.read(),
          library: context.read(),
          clients: context.read(),
        ),
      ),
      Provider<GgufRepository>(
        create: (context) => GgufRepositoryRemote(service: context.read()),
      ),
      Provider<SessionRepository>(
        create: (context) =>
            SessionRepositoryLocal(sessionService: context.read()),
      ),
      Provider<LinkLauncher>(create: (_) => const UrlLinkLauncher()),
      ...appViewModels,
    ];

/// View models that live above the router because every screen uses them.
/// Needs the theme, session, rewards, lesson, progress, project and tour
/// progress repositories provided above it, real or fake.
List<SingleChildWidget> get appViewModels => [
      ChangeNotifierProvider(
        create: (context) => ThemeViewModel(themeRepository: context.read()),
      ),
      ChangeNotifierProvider(
        create: (context) =>
            SessionViewModel(sessionRepository: context.read()),
      ),
      ChangeNotifierProvider(
        create: (context) => CelebrationsViewModel(
          rewardsRepository: context.read(),
          lessonRepository: context.read(),
          progressRepository: context.read(),
          projectRepository: context.read(),
          tourProgressRepository: context.read(),
        ),
      ),
    ];
