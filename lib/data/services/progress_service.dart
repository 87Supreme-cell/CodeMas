import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/progress.dart';
import '../../utils/result.dart';

const String _keyPrefix = 'progress.';

/// Stores [Progress] in the app sandbox via shared_preferences.
///
/// Progress holds no personal data, so it is stored unencrypted; see
/// SECURITY.md (MASVS-STORAGE-1) for the reasoning.
class ProgressService {
  ProgressService(this._prefs);

  final SharedPreferences _prefs;

  Result<Progress> read(String lessonId) {
    final raw = _prefs.getString('$_keyPrefix$lessonId');
    if (raw == null) return Result.ok(Progress.empty(lessonId));
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) {
        throw const FormatException('Stored progress is not a JSON object');
      }
      return Result.ok(Progress.fromJson(decoded));
    } on FormatException catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<void>> write(Progress progress) async {
    final saved = await _prefs.setString(
      '$_keyPrefix${progress.lessonId}',
      jsonEncode(progress.toJson()),
    );
    return saved
        ? const Result.ok(null)
        : Result.error(Exception('Could not save progress'));
  }

  /// Removes every lesson's progress, and nothing else.
  Future<Result<void>> clearAll() async {
    final keys =
        _prefs.getKeys().where((key) => key.startsWith(_keyPrefix)).toList();
    for (final key in keys) {
      if (!await _prefs.remove(key)) {
        return Result.error(Exception('Could not reset progress'));
      }
    }
    return const Result.ok(null);
  }
}
