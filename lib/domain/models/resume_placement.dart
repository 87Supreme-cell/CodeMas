import 'package:flutter/foundation.dart';

import 'lesson.dart';
import 'resume_point.dart';

/// Where a saved [ResumePoint] lands among the sections a learner
/// focused on a language works through.
sealed class ResumePlacement {
  const ResumePlacement();
}

/// The point's lesson and section exist: resume at [sectionId], section
/// [sectionNumber] of [sectionCount] focused ones.
@immutable
final class PlacedResume extends ResumePlacement {
  const PlacedResume({
    required this.lesson,
    required this.sectionId,
    required this.sectionNumber,
    required this.sectionCount,
  });

  final Lesson lesson;
  final String sectionId;
  final int sectionNumber;
  final int sectionCount;
}

/// The point's lesson or section no longer exists; drop the point.
final class ResumeGone extends ResumePlacement {
  const ResumeGone();
}

/// The lesson has no sections for this focus; keep the point for when the
/// focus changes back, but show nothing.
final class ResumeHidden extends ResumePlacement {
  const ResumeHidden();
}

/// Places [point] for [focus]. A section folded away for [focus] (e.g.
/// after switching language) resumes at the nearest focused section
/// before it, or the first focused section.
ResumePlacement placeResume(
  ResumePoint point,
  List<Lesson> lessons,
  CodeLanguage? focus,
) {
  final lesson = lessons.where((l) => l.id == point.lessonId).firstOrNull;
  final savedIndex =
      lesson?.sections.indexWhere((s) => s.id == point.sectionId) ?? -1;
  if (lesson == null || savedIndex < 0) return const ResumeGone();

  final focused = lesson.sectionsFor(focus);
  if (focused.isEmpty) return const ResumeHidden();
  final section = lesson.sections
      .take(savedIndex + 1)
      .lastWhere(focused.contains, orElse: () => focused.first);
  return PlacedResume(
    lesson: lesson,
    sectionId: section.id,
    sectionNumber: focused.indexOf(section) + 1,
    sectionCount: focused.length,
  );
}

/// A recent-lessons entry with where it resumes.
typedef PlacedRecent = ({ResumePoint point, PlacedResume placed});

/// [recent] placed for [focus], in order, and the lessons that are gone so
/// the caller can drop them. Hidden entries are in neither list.
({List<PlacedRecent> placed, List<String> goneLessonIds}) placeRecent(
  List<ResumePoint> recent,
  List<Lesson> lessons,
  CodeLanguage? focus,
) {
  final placed = <PlacedRecent>[];
  final gone = <String>[];
  for (final point in recent) {
    switch (placeResume(point, lessons, focus)) {
      case final PlacedResume resume:
        placed.add((point: point, placed: resume));
      case ResumeGone():
        gone.add(point.lessonId);
      case ResumeHidden():
        continue;
    }
  }
  return (
    placed: List.unmodifiable(placed),
    goneLessonIds: List.unmodifiable(gone),
  );
}
