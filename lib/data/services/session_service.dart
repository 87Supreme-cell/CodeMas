import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/lesson.dart';
import '../../domain/models/resume_point.dart';
import '../../utils/result.dart';

const String _languageKey = 'session.language';
const String _resumeKey = 'session.resume';

/// Stores the chosen language and the resume point via shared_preferences.
/// Neither holds personal data, so they're stored unencrypted, like progress.
class SessionService {
  SessionService(this._prefs);

  final SharedPreferences _prefs;

  /// The chosen language, or null before the first choice or when the saved
  /// name belongs to a language this build no longer has.
  CodeLanguage? readLanguage() =>
      CodeLanguage.values.asNameMap()[_prefs.getString(_languageKey)];

  Future<Result<void>> writeLanguage(CodeLanguage language) =>
      _saved(_prefs.setString(_languageKey, language.name), 'language');

  Future<Result<void>> clearLanguage() =>
      _saved(_prefs.remove(_languageKey), 'language');

  Result<ResumePoint?> readResume() {
    final raw = _prefs.getString(_resumeKey);
    if (raw == null) return const Result.ok(null);
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) {
        throw const FormatException('Stored resume point is not a JSON object');
      }
      return Result.ok(ResumePoint.fromJson(decoded));
    } on FormatException catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<void>> writeResume(ResumePoint point) => _saved(
        _prefs.setString(_resumeKey, jsonEncode(point.toJson())),
        'resume point',
      );

  Future<Result<void>> clearResume() =>
      _saved(_prefs.remove(_resumeKey), 'resume point');

  Future<Result<void>> _saved(Future<bool> write, String what) async =>
      await write
          ? const Result.ok(null)
          : Result.error(Exception('Could not save $what'));
}
