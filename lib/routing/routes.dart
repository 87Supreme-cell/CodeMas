/// Every route path in the app, in one place.
abstract final class Routes {
  static const String home = '/';
  static const String lessonPattern = '/lesson/:lessonId';
  static const String quizPattern = '/lesson/:lessonId/quiz';

  static String lesson(String lessonId) => '/lesson/$lessonId';
  static String quiz(String lessonId) => '/lesson/$lessonId/quiz';
}
