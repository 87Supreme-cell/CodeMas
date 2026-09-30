import 'package:flutter/foundation.dart';

import '../../../domain/models/badge.dart';
import '../../../domain/models/lesson.dart';

/// Something a learner just did that may deserve a celebration.
enum RewardEvent {
  lessonCompleted,
  quizPassed,
  tutorSessionFinished,
  tourCompleted
}

/// An overlay covers the screen with the celebrating CODEy; a toast is a
/// small happy CODEy with a short line.
enum CelebrationStyle { overlay, toast }

@immutable
class Celebration {
  const Celebration({required this.style, required this.title, this.badge});

  factory Celebration.forEvent(RewardEvent event) => switch (event) {
        RewardEvent.lessonCompleted => const Celebration(
            style: CelebrationStyle.overlay, title: 'Lesson complete!'),
        RewardEvent.tourCompleted => const Celebration(
            style: CelebrationStyle.overlay, title: 'Tour complete!'),
        RewardEvent.quizPassed => const Celebration(
            style: CelebrationStyle.toast, title: 'Quiz passed'),
        RewardEvent.tutorSessionFinished => const Celebration(
            style: CelebrationStyle.toast, title: 'Session finished'),
      };

  factory Celebration.forBadge(RewardBadge badge) => Celebration(
        style: CelebrationStyle.overlay,
        title: 'Badge: ${badge.title}',
        badge: badge,
      );

  final CelebrationStyle style;

  /// Shown under CODEy and announced to screen readers.
  final String title;

  /// The badge being celebrated, if any.
  final RewardBadge? badge;

  /// The Finished badge offers the certificate; nothing else has an action.
  String? get actionLabel =>
      badge == RewardBadge.finished ? 'View certificate' : null;
}

/// The one celebration to show: nothing when switched off; otherwise the
/// highest newly earned badge, which takes the place of the event's own
/// celebration; otherwise the event's.
Celebration? decideCelebration({
  RewardEvent? event,
  required List<RewardBadge> newBadges,
  required bool isOn,
}) {
  if (!isOn) return null;
  if (newBadges.isNotEmpty) {
    return Celebration.forBadge(
      newBadges.reduce((a, b) => a.index >= b.index ? a : b),
    );
  }
  return event == null ? null : Celebration.forEvent(event);
}

/// Where view models report what just happened. [language] is the chosen
/// language, for the badge check; without one only [event] counts. With no
/// [event], only newly earned badges celebrate.
abstract interface class CelebrationSink {
  Future<void> celebrate({RewardEvent? event, CodeLanguage? language});
}
