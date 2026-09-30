import '../domain/models/lesson.dart';

/// Every route path in the app, in one place. `*Segment` values are child
/// paths, relative to their parent route.
abstract final class Routes {
  static const String home = '/';
  static const String languageSegment = 'language/:languageId';
  static const String learn = '/learn';
  static const String lessonSegment = 'lesson/:lessonId';
  static const String quizSegment = 'quiz';
  static const String library = '/library';
  static const String guideSegment = ':guideId';
  static const String teacher = '/teacher';
  static const String tutorSessionSegment = 'session/:lessonId';
  static const String extraCredit = '/extra-credit';
  static const String projectSegment = 'project/:projectId';
  static const String tourSegment = 'tour';
  static const String resources = '/resources';
  static const String settings = '/settings';
  static const String recent = '/recent';
  static const String progress = '/progress';

  /// The certificate, once the finish line is reached.
  static const String finished = '/finished';

  /// The path prefix every language page lives under, shared with the
  /// router's redirect gate so the two never drift apart.
  static const String languagePrefix = '/language/';

  static String language(CodeLanguage language) =>
      '$languagePrefix${language.name}';

  /// A lesson, optionally scrolled to [sectionId] once it opens.
  ///
  /// [jump] makes this navigation distinct from any other, even one with
  /// the same [sectionId]: pass [newJump] when opening a section from a
  /// place the lesson might already be open in (e.g. the Teacher's "Open in
  /// the lesson" or the quiz's Reread), so the lesson scrolls to it again
  /// even if the learner had scrolled away since it was last opened there.
  /// Deep links and ordinary lesson-card navigation omit it.
  static String lesson(String lessonId, {String? sectionId, int? jump}) {
    final params = <String, String>{
      if (sectionId != null) 'section': sectionId,
      if (jump != null) 'jump': '$jump',
    };
    return Uri(
      path: '$learn/lesson/$lessonId',
      queryParameters: params.isEmpty ? null : params,
    ).toString();
  }

  static int _nextJump = 0;

  /// A marker for [lesson]'s [jump] parameter, distinct from every other
  /// call: an increasing counter, so equality alone tells two requests
  /// apart without depending on the system clock.
  static int newJump() => _nextJump++;

  static String quiz(String lessonId) => '$learn/lesson/$lessonId/quiz';

  /// A tutor session, inside the Teacher tab.
  static String tutorSession(String lessonId) => '$teacher/session/$lessonId';

  static String guide(String guideId) => '$library/$guideId';

  /// An Extra credit project's page, inside the Extra credit tab.
  static String project(String projectId) => '$extraCredit/project/$projectId';

  /// The guided tour of a project.
  static String tour(String projectId) => '${project(projectId)}/tour';
}
