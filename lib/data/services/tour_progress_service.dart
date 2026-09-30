import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/tour_record.dart';
import '../../utils/result.dart';

const String _keyPrefix = 'tour.';

/// Stores each project's [TourRecord] via shared_preferences. Like lesson
/// progress, it holds no personal data, so it is stored unencrypted.
class TourProgressService {
  TourProgressService(this._prefs);

  final SharedPreferences _prefs;

  Result<TourRecord> read(String projectId) {
    final raw = _prefs.getString('$_keyPrefix$projectId');
    if (raw == null) return Result.ok(TourRecord.empty(projectId));
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) {
        throw const FormatException('Stored tour record is not a JSON object');
      }
      final record = TourRecord.fromJson(decoded);
      if (record.projectId != projectId) {
        throw FormatException(
          'Stored tour record has projectId ${record.projectId}, expected $projectId',
        );
      }
      return Result.ok(record);
    } on FormatException catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<void>> write(TourRecord record) async {
    final saved = await _prefs.setString(
      '$_keyPrefix${record.projectId}',
      jsonEncode(record.toJson()),
    );
    return saved
        ? const Result.ok(null)
        : Result.error(Exception('Could not save the tour'));
  }

  /// Every stored record that can be read; unreadable ones are logged and
  /// left out.
  List<TourRecord> readAll() {
    final records = <TourRecord>[];
    for (final key in _prefs.getKeys().where((k) => k.startsWith(_keyPrefix))) {
      switch (read(key.substring(_keyPrefix.length))) {
        case Ok(:final value):
          records.add(value);
        case Error(:final error):
          debugPrint('Unreadable tour record $key: $error');
      }
    }
    return List.unmodifiable(records);
  }
}
