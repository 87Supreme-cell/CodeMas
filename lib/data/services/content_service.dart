import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/models/app_config.dart';
import '../../domain/models/language_profile.dart';
import '../../domain/models/lesson.dart';
import '../../domain/models/library_guide.dart';
import '../../domain/models/project.dart';
import '../../domain/models/quiz.dart';
import '../../domain/models/teacher_notes.dart';
import '../../utils/result.dart';

const String lessonsDirectory = 'content/lessons/';
const String quizzesDirectory = 'content/quizzes/';
const String languagesDirectory = 'content/languages/';
const String libraryDirectory = 'content/library/';
const String teacherDirectory = 'content/teacher/';
const String projectsDirectory = 'content/projects/';
const String appConfigPath = 'content/app.json';

/// A content file that should be bundled but isn't.
class ContentNotFoundException implements Exception {
  const ContentNotFoundException(this.path);

  final String path;

  @override
  String toString() => 'ContentNotFoundException: no bundled asset at $path';
}

/// Reads the JSON bundled from the `content/` folder.
///
/// This is the only class that touches the asset bundle. It never throws:
/// missing or malformed content comes back as [Result.error].
class ContentService {
  ContentService(this._bundle);

  final AssetBundle _bundle;

  /// The bundled teacher-notes paths, read from the asset manifest once.
  Future<Set<String>>? _teacherPaths;

  Future<Result<List<Lesson>>> loadLessons() => _loadAll(
        lessonsDirectory,
        Lesson.fromJson,
        (a, b) => a.order.compareTo(b.order),
      );

  /// Every language profile, in [CodeLanguage] order.
  Future<Result<List<LanguageProfile>>> loadLanguages() => _loadAll(
        languagesDirectory,
        LanguageProfile.fromJson,
        (a, b) => a.language.index.compareTo(b.language.index),
      );

  /// Every library guide for every language, sorted by title.
  Future<Result<List<LibraryGuide>>> loadGuides() => _loadAll(
        libraryDirectory,
        LibraryGuide.fromJson,
        (a, b) => a.title.compareTo(b.title),
      );

  /// Every bundled project, sorted by title.
  Future<Result<List<Project>>> loadProjects() => _loadAll(
        projectsDirectory,
        Project.fromJson,
        (a, b) => a.title.compareTo(b.title),
      );

  /// The app settings bundled in `content/app.json`.
  Future<Result<AppConfig>> loadAppConfig() =>
      _loadOne(appConfigPath, AppConfig.fromJson);

  Future<Result<Quiz>> loadQuiz(String quizId) =>
      _loadOne('$quizzesDirectory$quizId.json', Quiz.fromJson);

  /// The teacher notes for [lessonId]. A lesson without a file comes back
  /// as a [ContentNotFoundException] error, without requesting the file:
  /// on the web a request for a missing asset logs a 404.
  Future<Result<TeacherNotes>> loadTeacherNotes(String lessonId) async {
    final path = '$teacherDirectory$lessonId.json';
    if (!await _isBundled(path)) {
      return Result.error(ContentNotFoundException(path));
    }
    return _loadOne(path, TeacherNotes.fromJson);
  }

  /// Whether the asset manifest lists [path]. If the manifest can't be read,
  /// assumes it might be there and lets the load itself decide.
  Future<bool> _isBundled(String path) async {
    try {
      final paths = await (_teacherPaths ??= _listTeacherPaths());
      return paths.contains(path);
    } on Object catch (e) {
      _teacherPaths = null;
      debugPrint('Could not read the asset manifest: $e');
      return true;
    }
  }

  Future<Set<String>> _listTeacherPaths() async {
    final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
    return Set.unmodifiable(
      manifest.listAssets().where((p) => p.startsWith(teacherDirectory)),
    );
  }

  /// Parses the one bundled JSON file at [path].
  Future<Result<T>> _loadOne<T>(
    String path,
    T Function(Map<String, Object?> json) parse,
  ) async {
    try {
      return Result.ok(parse(await _readJson(path)));
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// Parses every bundled JSON file under [directory], in [compare] order.
  Future<Result<List<T>>> _loadAll<T>(
    String directory,
    T Function(Map<String, Object?> json) parse,
    int Function(T a, T b) compare,
  ) async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
      final paths = manifest
          .listAssets()
          .where((p) => p.startsWith(directory) && p.endsWith('.json'));
      final items = [for (final path in paths) parse(await _readJson(path))]
        ..sort(compare);
      return Result.ok(List.unmodifiable(items));
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  Future<Map<String, Object?>> _readJson(String path) async {
    final String raw;
    try {
      raw = await _bundle.loadString(path);
    } on FlutterError {
      // A missing asset is a FlutterError (an Error, not an Exception).
      throw ContentNotFoundException(path);
    }
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw FormatException('$path must contain a JSON object');
    }
    return decoded;
  }
}
