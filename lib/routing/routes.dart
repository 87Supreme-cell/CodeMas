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
  static const String resources = '/resources';
  static const String settings = '/settings';
  static const String recent = '/recent';
  static const String progress = '/progress';

  /// The path prefix every language page lives under, shared with the
  /// router's redirect gate so the two never drift apart.
  static const String languagePrefix = '/language/';

  static String language(CodeLanguage language) =>
      '$languagePrefix${language.name}';

  /// A lesson, optionally scrolled to [sectionId] once it opens.
  static String lesson(String lessonId, {String? sectionId}) => Uri(
        path: '$learn/lesson/$lessonId',
        queryParameters: sectionId == null ? null : {'section': sectionId},
      ).toString();

  static String quiz(String lessonId) => '$learn/lesson/$lessonId/quiz';

  /// A tutor session, inside the Teacher tab.
  static String tutorSession(String lessonId) => '$teacher/session/$lessonId';

  static String guide(String guideId) => '$library/$guideId';
}
