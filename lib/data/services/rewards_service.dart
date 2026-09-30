import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../utils/result.dart';

const String celebrationsKey = 'settings.celebrations';
const String celebratedKey = 'rewards.celebrated';

/// Stores the Celebrations switch and the ids of the badges already
/// celebrated, via shared_preferences. Like lesson progress, it holds no
/// personal data, so it is stored unencrypted.
class RewardsService {
  RewardsService(this._prefs);

  final SharedPreferences _prefs;

  /// On unless switched off; a stored value of another type reads as on.
  bool readCelebrations() {
    final value = _prefs.get(celebrationsKey);
    return value is bool ? value : true;
  }

  Future<Result<void>> writeCelebrations(bool on) async =>
      await _prefs.setBool(celebrationsKey, on)
          ? const Result.ok(null)
          : Result.error(Exception('Could not save the Celebrations setting'));

  /// Read with `get`, not `getString`, so a value of the wrong type is an
  /// error result rather than a thrown TypeError.
  Result<Set<String>> readCelebrated() {
    final raw = _prefs.get(celebratedKey);
    if (raw == null) return Result.ok(Set.unmodifiable(<String>{}));
    try {
      if (raw is! String) {
        throw const FormatException(
          'Stored celebrated badges are not a string',
        );
      }
      final decoded = jsonDecode(raw);
      if (decoded is! List<Object?> || decoded.any((id) => id is! String)) {
        throw const FormatException(
          'Stored celebrated badges are not a JSON list of badge ids',
        );
      }
      return Result.ok(Set.unmodifiable(decoded.cast<String>()));
    } on FormatException catch (e) {
      return Result.error(e);
    }
  }

  /// Replaces the stored set with [badgeIds], sorted so the value is stable.
  Future<Result<void>> writeCelebrated(Set<String> badgeIds) async {
    final saved = await _prefs.setString(
      celebratedKey,
      jsonEncode([...badgeIds]..sort()),
    );
    return saved
        ? const Result.ok(null)
        : Result.error(Exception('Could not save the celebrated badges'));
  }

  /// Removes the celebrated badges, and nothing else.
  Future<Result<void>> clearCelebrated() async =>
      await _prefs.remove(celebratedKey)
          ? const Result.ok(null)
          : Result.error(Exception('Could not reset the celebrated badges'));
}
