import 'package:flutter/foundation.dart';

import '../../data/repositories/progress/progress_repository.dart';
import '../../domain/models/lesson.dart';
import '../../domain/models/progress.dart';
import '../../utils/result.dart';

/// Each lesson's progress, keyed by lesson id. A record that can't be read
/// is logged and left out (shown as no progress) so one bad record doesn't
/// hide the rest.
Future<Map<String, Progress>> loadLessonProgress(
  ProgressRepository repository,
  List<Lesson> lessons,
) async {
  final progress = <String, Progress>{};
  for (final lesson in lessons) {
    switch (await repository.getProgress(lesson.id)) {
      case Ok(:final value):
        progress[lesson.id] = value;
      case Error(:final error):
        debugPrint('Unreadable progress for ${lesson.id}: $error');
    }
  }
  return Map.unmodifiable(progress);
}
