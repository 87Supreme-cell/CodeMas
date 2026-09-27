import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/repositories/lesson/lesson_repository.dart';
import '../data/repositories/lesson/lesson_repository_local.dart';
import '../data/repositories/progress/progress_repository.dart';
import '../data/repositories/progress/progress_repository_local.dart';
import '../data/services/content_service.dart';
import '../data/services/progress_service.dart';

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
      Provider<LessonRepository>(
        create: (context) =>
            LessonRepositoryLocal(contentService: context.read()),
      ),
      Provider<ProgressRepository>(
        create: (context) =>
            ProgressRepositoryLocal(progressService: context.read()),
      ),
    ];
