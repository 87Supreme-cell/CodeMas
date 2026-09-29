import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../domain/models/ai_provider.dart';
import '../../../utils/result.dart';

const String _providersKey = 'ai.providers';
const String _activeKey = 'ai.active';
String _keyKey(String providerId) => 'ai.key.$providerId';

/// Stores AI providers, the active one and remembered keys in this
/// browser's storage. Keys are stored apart from providers, one entry each.
class AiProviderService {
  AiProviderService(this._prefs);

  final SharedPreferences _prefs;

  /// The saved providers. An unreadable list, or an unreadable entry in it,
  /// is skipped rather than failing the app.
  List<AiProvider> readProviders() {
    final raw = _prefs.getString(_providersKey);
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<Object?>) return const [];
      return List.unmodifiable([
        for (final entry in decoded)
          if (_tryProvider(entry) case final provider?) provider,
      ]);
    } on FormatException catch (error) {
      debugPrint('Ignoring unreadable saved AI providers: $error');
      return const [];
    }
  }

  AiProvider? _tryProvider(Object? entry) {
    if (entry is! Map<String, Object?>) return null;
    try {
      return AiProvider.fromJson(entry);
    } on FormatException catch (error) {
      debugPrint('Ignoring an unreadable saved AI provider: $error');
      return null;
    }
  }

  Future<Result<void>> writeProviders(List<AiProvider> providers) => _saved(
        _prefs.setString(
          _providersKey,
          jsonEncode([for (final provider in providers) provider.toJson()]),
        ),
        'AI providers',
      );

  String? readActiveId() => _prefs.getString(_activeKey);

  Future<Result<void>> writeActiveId(String? providerId) => _saved(
        providerId == null
            ? _prefs.remove(_activeKey)
            : _prefs.setString(_activeKey, providerId),
        'the active AI provider',
      );

  String? readKey(String providerId) => _prefs.getString(_keyKey(providerId));

  /// Saves [key] for [providerId]; null removes it.
  Future<Result<void>> writeKey(String providerId, String? key) => _saved(
        key == null
            ? _prefs.remove(_keyKey(providerId))
            : _prefs.setString(_keyKey(providerId), key),
        'the API key',
      );

  Future<Result<void>> _saved(Future<bool> write, String what) async =>
      await write
          ? const Result.ok(null)
          : Result.error(Exception('Could not save $what'));
}
