import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../utils/result.dart';

const String _key = 'tutor.finished';

/// Stores the ids of the lessons whose tutor session has been finished, as
/// one JSON list, via shared_preferences. Like lesson progress, it holds no
/// personal data, so it is stored unencrypted.
class TutorSessionService {
  TutorSessionService(this._prefs);

  final SharedPreferences _prefs;

  Result<Set<String>> read() {
    final raw = _prefs.getString(_key);
    if (raw == null) return Result.ok(Set.unmodifiable(<String>{}));
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<Object?> || decoded.any((id) => id is! String)) {
        throw const FormatException(
          'Stored tutor sessions are not a JSON list of lesson ids',
        );
      }
      return Result.ok(Set.unmodifiable(decoded.cast<String>()));
    } on FormatException catch (e) {
      return Result.error(e);
    }
  }

  /// Adds [lessonId] to the finished set. An unreadable stored set is
  /// replaced rather than kept failing every later save.
  Future<Result<void>> markFinished(String lessonId) async {
    final finished = switch (read()) {
      Ok(:final value) => value,
      Error() => const <String>{},
    };
    if (finished.contains(lessonId)) return const Result.ok(null);
    final saved = await _prefs.setString(
      _key,
      jsonEncode([...finished, lessonId]),
    );
    return saved
        ? const Result.ok(null)
        : Result.error(Exception('Could not save the tutor session'));
  }

  /// Removes every finished session, and nothing else.
  Future<Result<void>> clear() async => await _prefs.remove(_key)
      ? const Result.ok(null)
      : Result.error(Exception('Could not reset tutor sessions'));
}
