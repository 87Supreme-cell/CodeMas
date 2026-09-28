import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/lesson.dart';
import '../../domain/models/resume_point.dart';
import '../../utils/result.dart';

const String _languageKey = 'session.language';
const String _recentKey = 'session.recent';

/// Where builds before the Recent list kept their one resume point. Read
/// as a one-entry list until the first write, which removes it.
const String _legacyResumeKey = 'session.resume';

/// Stores the chosen language and the recent lessons via shared_preferences.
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

  /// The recent lessons, newest first.
  Result<List<ResumePoint>> readRecent() {
    try {
      final raw = _prefs.getString(_recentKey);
      if (raw != null) return Result.ok(_decodeList(raw));
      final legacy = _prefs.getString(_legacyResumeKey);
      if (legacy == null) return const Result.ok([]);
      return Result.ok(List.unmodifiable([_decodePoint(jsonDecode(legacy))]));
    } on FormatException catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<void>> writeRecent(List<ResumePoint> recent) async {
    final saved = await _saved(
      _prefs.setString(
        _recentKey,
        jsonEncode([for (final point in recent) point.toJson()]),
      ),
      'recent lessons',
    );
    if (saved case Error()) return saved;
    return _dropLegacyResume();
  }

  Future<Result<void>> clearRecent() async {
    final removed = await _saved(_prefs.remove(_recentKey), 'recent lessons');
    if (removed case Error()) return removed;
    return _dropLegacyResume();
  }

  /// Removes the legacy resume key, if it is still there. A no-op write
  /// when it is already gone, so every save or clear doesn't repeat a
  /// platform write that has nothing left to do.
  Future<Result<void>> _dropLegacyResume() async {
    if (!_prefs.containsKey(_legacyResumeKey)) return const Result.ok(null);
    return _saved(_prefs.remove(_legacyResumeKey), 'recent lessons');
  }

  List<ResumePoint> _decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List<Object?>) {
      throw const FormatException('Stored recent lessons are not a JSON list');
    }
    return List.unmodifiable(decoded.map(_decodePoint));
  }

  ResumePoint _decodePoint(Object? decoded) {
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Stored resume point is not a JSON object');
    }
    return ResumePoint.fromJson(decoded);
  }

  Future<Result<void>> _saved(Future<bool> write, String what) async =>
      await write
          ? const Result.ok(null)
          : Result.error(Exception('Could not save $what'));
}
