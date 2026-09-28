import 'package:flutter/foundation.dart';

import '../../data/repositories/session/session_repository.dart';
import '../../domain/models/lesson.dart';
import '../../domain/models/resume_placement.dart';
import '../../domain/models/resume_point.dart';
import '../../utils/result.dart';

/// The learner's recent lessons placed for [focus], newest first. Drops
/// entries whose lesson or section no longer exists, and clears a list
/// that can't be read (logging either way), so nothing on screen leads
/// nowhere.
Future<List<PlacedRecent>> loadPlacedRecent(
  SessionRepository session,
  List<Lesson> lessons,
  CodeLanguage? focus,
) async {
  final recentResult = await session.getRecent();
  if (recentResult case Error(:final error)) {
    debugPrint('Unreadable recent lessons, clearing them: $error');
    _logFailure(await session.clearRecent(), 'clear the recent lessons');
    return const [];
  }
  final (:placed, :goneLessonIds) = placeRecent(
    (recentResult as Ok<List<ResumePoint>>).value,
    lessons,
    focus,
  );
  for (final lessonId in goneLessonIds) {
    _logFailure(
        await session.removeRecent(lessonId), 'drop recent lesson $lessonId');
  }
  return placed;
}

void _logFailure(Result<void> result, String what) {
  if (result case Error(:final error)) debugPrint('Could not $what: $error');
}
