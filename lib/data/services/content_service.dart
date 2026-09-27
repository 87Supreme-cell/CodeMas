import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/models/lesson.dart';
import '../../domain/models/quiz.dart';
import '../../utils/result.dart';

const String lessonsDirectory = 'content/lessons/';
const String quizzesDirectory = 'content/quizzes/';

/// A content file that should be bundled but isn't.
class ContentNotFoundException implements Exception {
  const ContentNotFoundException(this.path);

  final String path;

  @override
  String toString() => 'ContentNotFoundException: no bundled asset at $path';
}

/// Reads lesson and quiz JSON bundled from the `content/` folder.
///
/// This is the only class that touches the asset bundle. It never throws:
/// missing or malformed content comes back as [Result.error].
class ContentService {
  ContentService(this._bundle);

  final AssetBundle _bundle;

  Future<Result<List<Lesson>>> loadLessons() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
      final paths = manifest
          .listAssets()
          .where((p) => p.startsWith(lessonsDirectory) && p.endsWith('.json'));
      final lessons = [
        for (final path in paths) Lesson.fromJson(await _readJson(path)),
      ]..sort((a, b) => a.order.compareTo(b.order));
      return Result.ok(List.unmodifiable(lessons));
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<Quiz>> loadQuiz(String quizId) async {
    try {
      final json = await _readJson('$quizzesDirectory$quizId.json');
      return Result.ok(Quiz.fromJson(json));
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
