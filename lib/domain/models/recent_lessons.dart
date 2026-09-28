import 'resume_point.dart';

/// How many lessons the Recent list keeps.
const int maxRecentLessons = 5;

/// [recent] with [point] first, replacing any earlier entry for the same
/// lesson, trimmed to [maxRecentLessons]. Newest first.
List<ResumePoint> recentWith(List<ResumePoint> recent, ResumePoint point) =>
    List.unmodifiable([
      point,
      ...recent.where((p) => p.lessonId != point.lessonId),
    ].take(maxRecentLessons));

/// [recent] without the entry for [lessonId].
List<ResumePoint> recentWithout(List<ResumePoint> recent, String lessonId) =>
    List.unmodifiable(recent.where((p) => p.lessonId != lessonId));
